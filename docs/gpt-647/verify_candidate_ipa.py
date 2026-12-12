"""Validate an unsigned candidate archive and write its SHA256 receipt."""
import argparse
import hashlib
import plistlib
import zipfile
from pathlib import Path, PurePosixPath


def verify(path: Path) -> str:
    with zipfile.ZipFile(path) as z:
        names = z.namelist()
        assert len(names) == len(set(names)), 'duplicate ZIP entries'
        assert all(n.startswith('Payload/') and '..' not in PurePosixPath(n).parts and '\\' not in n for n in names), 'unexpected archive paths'
        assert z.testzip() is None, 'CRC failure'
        prefix = 'Payload/Kanyu.app/'
        info = plistlib.loads(z.read(prefix + 'Info.plist'))
        expected = {'CFBundleIdentifier': 'com.kanyu.survey', 'CFBundleShortVersionString': '1.0', 'CFBundleVersion': '647', 'MinimumOSVersion': '17.0'}
        for key, value in expected.items():
            assert info.get(key) == value, (key, info.get(key), value)
        exe = info.get('CFBundleExecutable')
        assert isinstance(exe, str) and exe and '/' not in exe and '\\' not in exe and exe not in ('.', '..')
        assert z.getinfo(prefix + exe).file_size > 0, 'missing or empty executable'
    with path.open('rb') as f:
        return hashlib.file_digest(f, 'sha256').hexdigest()


def smoke() -> None:
    import subprocess
    import tempfile
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        app = root / 'Payload/Kanyu.app'
        app.mkdir(parents=True)
        info = {'CFBundleIdentifier':'com.kanyu.survey', 'CFBundleShortVersionString':'1.0', 'CFBundleVersion':'647', 'MinimumOSVersion':'17.0', 'CFBundleExecutable':'Kanyu'}
        (app / 'Info.plist').write_bytes(plistlib.dumps(info))
        (app / 'Kanyu').write_bytes(b'synthetic executable, not a device binary')
        good = root / 'good.ipa'
        subprocess.run(['zip', '-qry', str(good), 'Payload'], cwd=root, check=True)
        assert verify(good) == hashlib.sha256(good.read_bytes()).hexdigest()
        missing = root / 'missing.ipa'
        subprocess.run(['zip', '-qry', str(missing), 'Kanyu.app'], cwd=app.parent, check=True)
        try:
            verify(missing)
        except (AssertionError, KeyError):
            pass
        else:
            raise AssertionError('missing Payload accepted')
        info['CFBundleVersion'] = '646'
        (app / 'Info.plist').write_bytes(plistlib.dumps(info))
        wrong = root / 'wrong.ipa'
        subprocess.run(['zip', '-qry', str(wrong), 'Payload'], cwd=root, check=True)
        try:
            verify(wrong)
        except AssertionError:
            pass
        else:
            raise AssertionError('wrong build accepted')
        print('PASS 3 packaging smoke checks (synthetic bundle, not an IPA build)')


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('ipa', type=Path, nargs='?')
    parser.add_argument('--self-test', action='store_true')
    args = parser.parse_args()
    if args.self_test:
        smoke()
    else:
        if args.ipa is None:
            parser.error('ipa required')
        digest = verify(args.ipa)
        args.ipa.with_name('SHA256SUMS.txt').write_text(digest + '  ' + args.ipa.name + '\n')
        print(digest)
