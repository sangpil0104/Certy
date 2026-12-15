"""Fetch only the local OCR and PDF runtime needed by Certy Web."""

import base64
import hashlib
import io
from pathlib import Path
import tarfile
from urllib.request import urlopen


DEST = Path(__file__).resolve().parents[1] / "web" / "scan-assets"


def install(package, version, digest, files, dirs=()):
    name = package.split("/")[-1]
    url = f"https://registry.npmjs.org/{package}/-/{name}-{version}.tgz"
    print(f"Preparing {package} {version}")
    with urlopen(url, timeout=60) as response:
        archive = response.read()
    if hashlib.sha512(archive).digest() != base64.b64decode(digest):
        raise ValueError(f"Invalid SHA-512 digest for {package}")
    with tarfile.open(fileobj=io.BytesIO(archive), mode="r:gz") as tar:
        for member in tar.getmembers():
            src = member.name.removeprefix("package/")
            if not member.isfile():
                continue
            if src in files:
                dst = files[src]
            elif src.startswith(dirs):
                dst = src
            else:
                continue
            target = (DEST / dst).resolve()
            if not target.is_relative_to(DEST):
                raise ValueError("Unexpected asset path")
            target.parent.mkdir(parents=True, exist_ok=True)
            with tar.extractfile(member) as data:
                target.write_bytes(data.read())


if __name__ == "__main__":
    install(
        "tesseract.js",
        "6.0.1",
        "/sPvMvrCtgxnNRCjbTYbr7BRu0yfWDsMZQ2a/T5aN/L1t8wUQN6tTWv6p6FwzpoEBA0jrN2UD2SX4QQFRdoDbA==",
        {
            "dist/tesseract.esm.min.js": "tesseract.esm.min.js",
            "dist/worker.min.js": "worker.min.js",
            "dist/tesseract.min.js.LICENSE.txt": "tesseract.min.js.LICENSE.txt",
            "dist/worker.min.js.LICENSE.txt": "worker.min.js.LICENSE.txt",
            "LICENSE.md": "LICENSE-tesseract.md",
        },
    )
    install(
        "tesseract.js-core",
        "6.1.2",
        "pv4GjmramjdObhDyR1q85Td8X60Puu/lGQn7Kw2id05LLgHhAcWgnz6xSdMCSxBMWjQDmMyDXPTC2aqADdpiow==",
        {
            "tesseract-core-lstm.wasm.js": "tesseract-core-lstm.wasm.js",
            "tesseract-core-simd-lstm.wasm.js": "tesseract-core-simd-lstm.wasm.js",
            "LICENSE": "LICENSE-tesseract-core.txt",
        },
    )
    for lang, digest in {
        "eng": "mbTumm6KQPUHyzTPQaF3ObXYnx0SqqfV2nabqFVQBwD6Kl7PhGSLSzOlfFTWy0P3BjghaSKA2W9GB19Jk+ZcTg==",
        "kor": "tepYhsYiRJ8E44R27MHxVteEDDLfYQxuvM6u4JlEHcCYqwpefvI5TGzoMgB67kunOvtyEJYtT5zfJ/6R6FVU9w==",
    }.items():
        install(
            f"@tesseract.js-data/{lang}",
            "1.0.0",
            digest,
            {f"4.0.0_best_int/{lang}.traineddata.gz": f"{lang}.traineddata.gz"},
        )
    install(
        "pdfjs-dist",
        "6.5.438",
        "vg8Pw1x+AFKy4AMDvhuWl5cOYV8d698UoEANoFFhc79hqXDnZQqnOXoxw3HG907WHOg1JYOvLhP756boddFxpA==",
        {
            "legacy/build/pdf.min.mjs": "pdf.min.mjs",
            "legacy/build/pdf.worker.min.mjs": "pdf.worker.min.mjs",
            "LICENSE": "LICENSE-pdfjs.txt",
        },
        ("cmaps/", "standard_fonts/", "wasm/", "iccs/"),
    )
