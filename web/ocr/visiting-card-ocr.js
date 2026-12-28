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
      const result = await worker.recognize(new Blob([bytes]));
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
