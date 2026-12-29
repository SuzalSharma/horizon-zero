// High-Res PNG Photo Capture & Composite WebM Video Recorder
window.HZ_Recorder = (function () {
  function create(glCanvas, overlayCanvas, onToast) {
    let mediaRecorder = null;
    let chunks = [];
    let recording = false;
    let compCanvas = null;
    let compCtx = null;
    let compRaf = null;

    function capturePNG(worldId) {
      try {
        const w = glCanvas.width;
        const h = glCanvas.height;
        const c = document.createElement('canvas');
        c.width = w;
        c.height = h;
        const ctx = c.getContext('2d');
        ctx.drawImage(glCanvas, 0, 0, w, h);
        ctx.drawImage(overlayCanvas, 0, 0, w, h);
        const url = c.toDataURL('image/png');
        const a = document.createElement('a');
        a.href = url;
        a.download = `HORIZON_ZERO_${worldId}_${Date.now()}.png`;
        a.click();
        if (onToast) onToast(`CAPTURED ${w}×${h} PNG`);
      } catch (e) {
        console.error('[REC] PNG capture failed:', e);
        if (onToast) onToast('PNG CAPTURE FAILED');
      }
    }

    function toggleVideo(worldId) {
      if (recording) {
        recording = false;
        if (compRaf) cancelAnimationFrame(compRaf);
        if (mediaRecorder && mediaRecorder.state !== 'inactive') mediaRecorder.stop();
        return false;
      }
      if (!window.MediaRecorder) {
        if (onToast) onToast('VIDEO RECORDING UNSUPPORTED');
        return false;
      }
      compCanvas = document.createElement('canvas');
      compCanvas.width = glCanvas.width;
      compCanvas.height = glCanvas.height;
      compCtx = compCanvas.getContext('2d');

      const pump = () => {
        if (!recording) return;
        compCtx.drawImage(glCanvas, 0, 0, compCanvas.width, compCanvas.height);
        compCtx.drawImage(overlayCanvas, 0, 0, compCanvas.width, compCanvas.height);
        compRaf = requestAnimationFrame(pump);
      };

      const stream = compCanvas.captureStream(30);
      const mime = MediaRecorder.isTypeSupported('video/webm;codecs=vp9')
        ? 'video/webm;codecs=vp9'
        : 'video/webm';
      try {
        mediaRecorder = new MediaRecorder(stream, { mimeType: mime, videoBitsPerSecond: 8_000_000 });
      } catch {
        mediaRecorder = new MediaRecorder(stream);
      }
      chunks = [];
      mediaRecorder.ondataavailable = (e) => {
        if (e.data && e.data.size > 0) chunks.push(e.data);
      };
      mediaRecorder.onstop = () => {
        const blob = new Blob(chunks, { type: mime });
        const url = URL.createObjectURL(blob);
        const a = document.createElement('a');
        a.href = url;
        a.download = `HORIZON_ZERO_${worldId}_${Date.now()}.webm`;
        a.click();
        setTimeout(() => URL.revokeObjectURL(url), 4000);
        if (onToast) onToast('SAVED WEBM CLIP');
      };
      recording = true;
      mediaRecorder.start();
      pump();
      if (onToast) onToast('RECORDING WEBM… CLICK REC TO STOP');
      return true;
    }

    return {
      capturePNG,
      toggleVideo,
      isRecording: () => recording,
    };
  }
  return { create };
})();
