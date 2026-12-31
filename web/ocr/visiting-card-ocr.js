/* OCR runs entirely within the browser, using same-origin engine and language files. */
(() => {
  const directory = new URL('./', document.currentScript.src);
  let engine;
  function loadEngine() {
    if (!engine) {
      engine = new Promise((resolve, reject) => {
        const script = document.createElement('script');
        script.src = new URL('tesseract.min.js', directory).href;
        script.onload = resolve;
        script.onerror = () => {
          engine = undefined;
          script.remove();
          reject(new Error('OCR engine unavailable'));
        };
        document.head.appendChild(script);
      });
    }
    return engine;
  }
  // Detect a rectangular card against a contrasting, plain background.
  // Keep the original when the four boundaries are not sufficiently clear.
  async function cardCanvas(bytes) {
    const image = await createImageBitmap(new Blob([bytes]));
    try {
      const canvas = document.createElement('canvas');
      canvas.width = image.width;
      canvas.height = image.height;
      canvas.getContext('2d').drawImage(image, 0, 0);
      const sample = document.createElement('canvas');
      const scale = Math.min(1, 320 / Math.max(image.width, image.height));
      sample.width = Math.max(1, Math.round(image.width * scale));
      sample.height = Math.max(1, Math.round(image.height * scale));
      const context = sample.getContext('2d', {willReadFrequently: true});
      context.drawImage(image, 0, 0, sample.width, sample.height);
      const {width: w, height: h} = sample;
      const pixels = context.getImageData(0, 0, w, h).data;
      const edge = (vertical, position) => {
        const limit = vertical ? h : w;
        let hits = 0, count = 0;
        for (let i = Math.floor(limit * .2); i < limit * .8; i++) {
          const a = vertical ? (i * w + position - 1) * 4 : ((position - 1) * w + i) * 4;
          const b = vertical ? a + 4 : a + w * 4;
          if (Math.max(...[0, 1, 2].map(c => Math.abs(pixels[a+c] - pixels[b+c]))) > 25) hits++;
          count++;
        }
        return hits / Math.max(1, count);
      };
      function boundary(vertical, far) {
        const size = vertical ? w : h;
        let best = 0, at = null;
        for (let i = 2; i < size * .3; i++) {
          const position = far ? size - i : i;
          const score = edge(vertical, position);
          if (score > best) { best = score; at = position; }
        }
        return best > .48 ? at : null;
      }
      const left = boundary(true, false), right = boundary(true, true);
      const top = boundary(false, false), bottom = boundary(false, true);
      if ([left, right, top, bottom].some(v => v === null)) return {canvas, cropped: false};
      const x = Math.max(0, Math.floor((left - 2) / scale));
      const y = Math.max(0, Math.floor((top - 2) / scale));
      const cw = Math.min(image.width - x, Math.ceil((right-left+4) / scale));
      const ch = Math.min(image.height - y, Math.ceil((bottom-top+4) / scale));
      const ratio = cw / ch;
      if (cw < image.width * .45 || ch < image.height * .45 ||
          Math.max(ratio, 1/ratio) > 2.7 || Math.max(ratio, 1/ratio) < 1.15) return {canvas, cropped: false};
      canvas.width = cw;
      canvas.height = ch;
      canvas.getContext('2d').drawImage(image, x, y, cw, ch, 0, 0, cw, ch);
      return {canvas, cropped: true};
    } finally { image.close(); }
  }
  window.cropVisitingCard = async bytes => {
    const {canvas, cropped} = await cardCanvas(bytes);
    if (!cropped) return bytes;
    const blob = await new Promise(resolve => canvas.toBlob(resolve, 'image/jpeg', .94));
    return blob ? new Uint8Array(await blob.arrayBuffer()) : bytes;
  };
  window.readVisitingCard = async bytes => {
    await loadEngine();
    let worker;
    let timeout;
    const scanning = (async () => {
      worker = await Tesseract.createWorker('eng', 1, {
        workerPath: new URL('worker.min.js', directory).href,
        workerBlobURL: false,
        corePath: directory.href,
        langPath: directory.href,
        cacheMethod: 'none',
        gzip: true,
      });
            const {canvas} = await cardCanvas(bytes);
      const ctx = canvas.getContext('2d');
      const img = ctx.getImageData(0, 0, canvas.width, canvas.height);
      for (let i = 0; i < img.data.length; i += 4) {
        const gray = .299 * img.data[i] + .587 * img.data[i+1] + .114 * img.data[i+2];
        const contrast = Math.max(0, Math.min(255, (gray - 128) * 1.18 + 128));
        img.data[i] = img.data[i+1] = img.data[i+2] = contrast;
      }
      ctx.putImageData(img, 0, 0);
      await worker.setParameters({tessedit_pageseg_mode: '11'});
      let result = await worker.recognize(canvas);
      if (result.data.confidence < 65) {
        await worker.setParameters({tessedit_pageseg_mode: '3'});
        const alternate = await worker.recognize(new Blob([bytes]));
        if (alternate.data.confidence > result.data.confidence) result = alternate;
      }
      return result.data.text;
    })();
    try {
      return await Promise.race([
        scanning,
        new Promise((_, reject) => {
          timeout = setTimeout(() => reject(new Error('OCR timed out')), 60000);
        }),
      ]);
    } finally {
      clearTimeout(timeout);
      if (worker) await worker.terminate();
      else scanning.finally(() => worker?.terminate()).catch(() => {});
    }
  };
})();
