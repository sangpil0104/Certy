"""Bundle only the compiled app, local launcher, and an end-user quick start."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
import subprocess
import sys

root = Path(__file__).resolve().parents[1]
out = root / 'dist' / 'Certy-Web.zip'
quick_start = """Certy · 자격증 지갑

모든 파일의 압축을 푼 다음 Windows에서 Certy.cmd를 실행하세요.
Python 3이 필요합니다. Mac에서는 이 폴더에서 python3 -I tool/preview.py를 실행하세요.
실행 창을 열어 둔 채 브라우저에서 아래 주소로 접속하세요.

내 지갑    http://localhost:4173/
예시 화면  http://localhost:4173/?demo=1

종료할 때는 실행 창에서 Ctrl+C를 누르세요.
이 버전은 같은 PC의 같은 브라우저와 주소에만 저장됩니다.
사이트 데이터를 지우면 지갑이 사라질 수 있으니 공용 PC에서는 예시 화면만 이용하세요.
발급 링크에서는 직접 해당 기관에 로그인해 주세요.
문의하거나 오류를 공유할 때는 자격번호 등 개인정보를 가려 주세요.
"""


def build():
    subprocess.run([sys.executable, '-I', str(root / 'tool/preview.py'), '--check'], check=True)
    out.parent.mkdir(exist_ok=True)
    files = [root / 'Certy.cmd', root / 'tool/preview.py']
    files.extend(p for p in (root / "build/web").rglob("*")
                 if p.is_file() and not p.name.startswith("."))
    with ZipFile(out, 'w', compression=ZIP_DEFLATED, compresslevel=6) as zip_file:
        zip_file.writestr("Certy/START.txt", quick_start.encode("utf-8-sig"))
        for f in files:
            zip_file.write(f, 'Certy/' + f.relative_to(root).as_posix())
    with ZipFile(out) as zip_file:
        if zip_file.testzip() is not None:
            raise RuntimeError('Invalid Certy archive')
        print(f"OK {len(zip_file.namelist())} files, {out.stat().st_size:,} bytes")


if __name__ == '__main__':
    build()
