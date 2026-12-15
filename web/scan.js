// Only same-origin, version-pinned code and language files are loaded.
// Workers are created on demand and released after each selection.
(() => {
  const root = new URL("scan-assets/", document.currentScript.src).href;
  const maxEdge = 2400;

  async function recognize(canvas) {
    const { default: tesseract } = await import(root + "tesseract.esm.min.js");
    const worker = await tesseract.createWorker(
      ["kor", "eng"], tesseract.OEM.LSTM_ONLY, {
        corePath: root,
        workerPath: root + "worker.min.js",
        workerBlobURL: false,
        langPath: root.slice(0, -1),
        cacheMethod: "none",
        errorHandler: () => {},
      }
    );
    try {
      const result = await worker.recognize(canvas);
      return result.data.text;
    } finally {
      await worker.terminate();
    }
  }

  async function readPdf(bytes, canvas) {
    const pdf = await import(root + "pdf.min.mjs");
    pdf.GlobalWorkerOptions.workerSrc = root + "pdf.worker.min.mjs";
    const task = pdf.getDocument({
      data: bytes.slice(),
      standardFontDataUrl: root + "standard_fonts/",
      wasmUrl: root + "wasm/",
      iccUrl: root + "iccs/",
      cMapUrl: root + "cmaps/",
      maxImageSize: 24000000,
      verbosity: 0,
    });
    try {
      const doc = await task.promise;
      const page = await doc.getPage(1);
      const content = await page.getTextContent();
      const text = content.items
        .map(item => (item.str || "") + (item.hasEOL ? "\n" : " ")).join("");
      if (text.replace(/[^a-zA-Z가-힣]/g, "").length >= 10) {
        return text;
      }
      const size = page.getViewport({ scale: 1 });
      const scale = maxEdge / Math.max(size.width, size.height);
      const viewport = page.getViewport({ scale });
      canvas.width = Math.ceil(viewport.width);
      canvas.height = Math.ceil(viewport.height);
      await page.render({ canvas, viewport }).promise;
    } finally {
      await task.destroy();
    }
    return recognize(canvas);
  }

  window.certyScan = async (bytes, pdf) => {
    const canvas = document.createElement("canvas");
    if (pdf) {
      return readPdf(bytes, canvas);
    }
    const source = await createImageBitmap(new Blob([bytes]));
    try {
      const scale = Math.min(1, maxEdge / Math.max(source.width, source.height));
      canvas.width = Math.round(source.width * scale);
      canvas.height = Math.round(source.height * scale);
      const ctx = canvas.getContext("2d");
      ctx.fillStyle = "#fff";
      ctx.fillRect(0, 0, canvas.width, canvas.height);
      ctx.drawImage(source, 0, 0, canvas.width, canvas.height);
    } finally {
      source.close();
    }
    return recognize(canvas);
  };
})();
