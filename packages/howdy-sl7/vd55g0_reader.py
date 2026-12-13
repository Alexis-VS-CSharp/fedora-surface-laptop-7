# SPDX-License-Identifier: MIT
# Howdy recorder for the Surface Laptop 7 VD55G0 IR camera (vd55g0 driver).
# OpenCV cannot read Y10P (10-bit MIPI packed): the CAMSS pipeline is set up with
# media-ctl, the raw stream is read through `v4l2-ctl --stream-to=-` and converted
# to 8 bits with numpy. The sensor alternates lit (IR LED) and ambient frames:
# read() only returns the brighter frame of each pair.
#
# API imitant cv2.VideoCapture : grab(), read(), release(), get(), set().
import re
import select
import subprocess
import time

import numpy as np

W, H = 644, 604
FMT = "Y10_1X10/%dx%d field:none" % (W, H)
CAP_PROP_FRAME_WIDTH, CAP_PROP_FRAME_HEIGHT = 3, 4
STALL = 2.0  # seconds without a byte from the stream = sensor stuck (e.g. after suspend)
STREAM_PAT = "v4l2-ctl -d .* --stream-mmap --stream-count=0 --stream-to=-"


def _run(*args):
	return subprocess.run(args, capture_output=True, text=True, check=True).stdout


class vd55g0_reader:
	def __init__(self, device_path=None, exposure=300, gain=0, csid="csid1", vfe="vfe1"):
		m = ["media-ctl", "-d", "/dev/media0"]
		topo = _run(*m, "-p")
		s = re.search(r"entity \d+: (vd55g0 \S+)", topo)
		if not s:
			raise RuntimeError("capteur vd55g0 absent (mauvais noyau / DTB ?)")
		sens = s.group(1)
		rdi = "msm_%s_rdi0" % vfe
		try:
			_run(*m, "-r")
		except subprocess.CalledProcessError:
			# EBUSY: an orphaned stream (compare.py whose PAM conversation was
			# abandoned, e.g. at resume) holds the pipeline. Kill it and retry.
			subprocess.run(["pkill", "-f", STREAM_PAT])
			time.sleep(0.5)
			_run(*m, "-r")
		_run(*m, "-l", "'%s':0 -> 'msm_csiphy0':0[1]" % sens)
		_run(*m, "-l", "'msm_csiphy0':1 -> 'msm_%s':0[1]" % csid)
		_run(*m, "-l", "'msm_%s':1 -> '%s':0[1]" % (csid, rdi))
		# a single -V: media-ctl only keeps the last one
		_run(*m, "-V", ", ".join("'%s':0 [fmt:%s]" % (e, FMT) for e in (sens, "msm_csiphy0", "msm_" + csid, rdi)))
		self.video = _run(*m, "-e", "msm_%s_video0" % vfe).strip()
		subdev = _run(*m, "-e", sens).strip()
		_run("v4l2-ctl", "-d", subdev, "-c", "exposure=%d" % exposure, "-c", "analogue_gain=%d" % gain)
		_run("v4l2-ctl", "-d", self.video, "--set-fmt-video=width=%d,height=%d,pixelformat=Y10P" % (W, H))
		fmt = _run("v4l2-ctl", "-d", self.video, "--get-fmt-video")
		self.bpl = int(re.search(r"Bytes per Line\s*:\s*(\d+)", fmt).group(1))
		self.size = int(re.search(r"Size Image\s*:\s*(\d+)", fmt).group(1))
		self.proc = subprocess.Popen(
			["v4l2-ctl", "-d", self.video, "--stream-mmap", "--stream-count=0", "--stream-to=-"],
			stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, bufsize=0)
		self.last = None

	def _raw(self):
		buf = bytearray()
		fd = self.proc.stdout
		while len(buf) < self.size:
			# a blocking read() never times out: if the sensor stops sending frames,
			# Howdy's timeout is never reached and the camera stays busy.
			if not select.select([fd], [], [], STALL)[0]:
				self.release()
				return None
			chunk = fd.read(self.size - len(buf))
			if not chunk:
				return None
			buf += chunk
		return buf

	def _frame(self):
		raw = self._raw()
		if raw is None:
			return None
		a = np.frombuffer(raw, np.uint8)[:self.bpl * H].reshape(H, self.bpl)
		# Y10P: 4 high bytes + 1 byte with the 2 low bits, per group of 4 pixels
		g = a[:, :W * 5 // 4].reshape(H, W // 4, 5)[:, :, :4]
		return np.ascontiguousarray(g.reshape(H, W))

	def grab(self):
		a, b = self._frame(), self._frame()
		if a is None or b is None:
			self.last = None
			return False
		self.last = a if a.mean() >= b.mean() else b
		return True

	def read(self):
		if not self.grab():
			return False, None
		# Howdy converts BGR -> grey: provide 3 channels
		return True, np.dstack([self.last] * 3)

	def get(self, prop):
		return {CAP_PROP_FRAME_WIDTH: W, CAP_PROP_FRAME_HEIGHT: H}.get(prop, 0)

	def set(self, prop, value):
		return False

	def isOpened(self):
		return self.proc.poll() is None

	def release(self):
		if self.proc and self.proc.poll() is None:
			self.proc.terminate()
			try:
				self.proc.wait(2)
			except subprocess.TimeoutExpired:
				self.proc.kill()
