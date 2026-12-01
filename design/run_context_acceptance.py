#!/usr/bin/env python3
"""Build and exercise a separate QA bundle; never uninstall or reset the production app.

Needs macOS, Xcode and XcodeGen. --generate-only can inspect the derived JSON spec elsewhere.
Existing project.yml, Tests/, UITests/ and golden data are not rewritten.
"""
import argparse
import json
import plistlib
import re
import shutil
import subprocess
import sys
import threading
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BUNDLE = 'com.kanyu.survey.contextqa'
CASES = {
    'light-standard': ('testLightStandard', 'light', 'large'),
    'dark-standard': ('testDarkStandard', 'dark', 'large'),
    'light-accessibility': ('testLightAccessibility', 'light', 'accessibility-extra-extra-extra-large'),
    'dark-accessibility': ('testDarkAccessibility', 'dark', 'accessibility-extra-extra-extra-large'),
}


def command(args, *, log=None, check=True):
    print('QA command: ' + ' '.join(map(str, args)), flush=True)
    if log:
        with log.open('w') as output:
            result = subprocess.run(list(map(str, args)), cwd=ROOT, stdout=output, stderr=subprocess.STDOUT)
        if check and result.returncode:
            lines = log.read_text(errors='replace').splitlines()
            diagnostic = [line for line in lines if re.search(r'error:|fatal error:|CompileAssetCatalogVariant|actool', line, re.IGNORECASE)]
            print('\n'.join(diagnostic[-80:] + lines[-60:]), flush=True)
            raise subprocess.CalledProcessError(result.returncode, args)
    else:
        result = subprocess.run(list(map(str, args)), cwd=ROOT, capture_output=True, text=True)
        if check and result.returncode:
            raise RuntimeError(result.stderr or result.stdout)
    return result


def specification(directory, suite="profile"):
    source = "ProfileContextTests.swift" if suite == "profile" else "PhysiognomyGuideTests.swift"
    return {
        'include': [{'path': str(ROOT / 'project.yml'), 'relativePaths': True}],
        'name': 'KanyuContext',
        'targets': {
            'Kanyu': {
                # Match production resource exclusions and folder-reference semantics.
                'sources:REPLACE': [
                    {'path': str(ROOT / 'Sources'), 'excludes': ['Info.plist']},
                    {'path': str(ROOT / 'Resources'), 'excludes': ['V3Art', 'V3Artwork.xcassets']},
                    {'path': str(ROOT / 'Resources/V3Art'), 'type': 'folder'},
                ],
                'settings': {'base': {'PRODUCT_BUNDLE_IDENTIFIER': BUNDLE}},
                'info': {'path': str(directory / 'ContextApp-Info.plist'), 'properties': {'CFBundleDisplayName': '三术合参 QA'}},
            },
            'KanyuContextUITests': {
                'type': 'bundle.ui-testing', 'platform': 'iOS',
                'sources': [str(ROOT / 'design/acceptance' / source)],
                'dependencies': [{'target': 'Kanyu'}],
                'settings': {'base': {'TEST_TARGET_NAME': 'Kanyu', 'SWIFT_VERSION': '5.9',
                                      'PRODUCT_BUNDLE_IDENTIFIER': BUNDLE + '.tests', 'GENERATE_INFOPLIST_FILE': 'YES'}},
            },
        },
        'schemes': {'KanyuContext': {'build': {'targets': {'Kanyu': 'all', 'KanyuContextUITests': ['test']}},
                                     'test': {'targets': ['KanyuContextUITests']}}},
    }


def _sample_loop(evidence, stop_event):
    """Sample the QA app main thread while the test runs; best effort, never fails the run.
    
    Keeps a ring of the 8 most recent samples so the hang window survives long runs.
    """
    count = 0
    while not stop_event.wait(10):
        try:
            found = subprocess.run(['pgrep', '-x', 'Kanyu'],
                                   capture_output=True, text=True, timeout=10)
            for pid in (found.stdout or '').split():
                if pid.isdigit():
                    target = evidence / f'main-thread-sample-{count % 8:02d}.txt'
                    subprocess.run(['sample', pid, '5', '-file', str(target)],
                                   capture_output=True, timeout=30)
                    count += 1
                    break
        except Exception:
            pass
        
def main():
        parser = argparse.ArgumentParser(description=__doc__)
        parser.add_argument('--case', choices=CASES, required=True)
        parser.add_argument('--generate-only', action='store_true')
        parser.add_argument('--suite', choices=['profile', 'guides'], default='profile')
        args = parser.parse_args()
        directory = ROOT / 'build/context'
        evidence = ROOT / 'build/context-evidence'
        directory.mkdir(parents=True, exist_ok=True)
        evidence.mkdir(parents=True, exist_ok=True)
        spec = directory / 'project.json'
        spec.write_text(json.dumps(specification(directory, args.suite), ensure_ascii=False, indent=2))
        if args.generate_only:
            print(spec)
            return
        if sys.platform != 'darwin':
            raise RuntimeError('Actual UI acceptance requires a macOS Xcode simulator; not run here')
        method, theme, content_size = CASES[args.case]
        commit = command(['git', 'rev-parse', 'HEAD']).stdout.strip()
        report = {'case': args.case, 'commit': commit, 'bundleIdentifier': BUNDLE, 'status': 'failure',
                  'suite': args.suite,
                  'scope': ('Synthetic profile lifecycle' if args.suite == 'profile' else 'Illustrated hand and face guide navigation') + ' through real UI in a separate simulator bundle; not hardware, iCloud or all tool algorithms'}
        result_bundle = directory / 'Results.xcresult'
        device = None
        try:
            # XcodeGen computes folder references relative to the spec directory.
            # Keep the generated project there too; a deeper output directory
            # shifts V3Art's path by one level (build/Resources/V3Art).
            generated = spec.parent
            assert (ROOT / 'Resources/V3Art').is_dir(), 'Missing source V3Art folder'
            command(['xcodegen', 'generate', '--spec', spec, '--project', generated])
            assert (generated / 'KanyuContext.xcodeproj/project.pbxproj').is_file(), 'QA project not generated'
            devices = json.loads(command(['xcrun', 'simctl', 'list', 'devices', 'available', '-j']).stdout)['devices']
            phones = [(runtime, item) for runtime, group in devices.items() for item in group if 'iPhone' in item['name']]
            assert phones, 'No iPhone simulator'
            runtime, phone = next((row for row in phones if row[1]['state'] == 'Booted'), phones[0])
            device = phone['udid']
            if phone['state'] != 'Booted':
                command(['xcrun', 'simctl', 'boot', device])
            command(['xcrun', 'simctl', 'bootstatus', device, '-b'])
            command(['xcrun', 'simctl', 'uninstall', device, BUNDLE], check=False)
            command(['xcrun', 'simctl', 'ui', device, 'appearance', theme])
            command(['xcrun', 'simctl', 'ui', device, 'content_size', content_size])
            report.update(device=phone['name'], runtime=runtime, appearance=theme,
                          contentSize=command(['xcrun', 'simctl', 'ui', device, 'content_size']).stdout.strip())
            common = ['xcodebuild', '-project', generated / 'KanyuContext.xcodeproj', '-scheme', 'KanyuContext',
                      '-destination', 'platform=iOS Simulator,id=' + device,
                      '-derivedDataPath', directory / 'DD', '-clonedSourcePackagesDirPath', ROOT / 'build/SourcePackages',
                      'CODE_SIGNING_ALLOWED=NO', 'CODE_SIGNING_REQUIRED=NO', 'CODE_SIGN_IDENTITY=']
            command(common + ['build-for-testing'], log=evidence / 'build.log')
            app = directory / 'DD/Build/Products/Debug-iphonesimulator/Kanyu.app'
            info = plistlib.loads((app / 'Info.plist').read_bytes())
            assert info['CFBundleIdentifier'] == BUNDLE, 'Refuse to exercise the normal app bundle'
            assert (app / 'V3Art').is_dir(), 'QA bundle lost production V3Art folder reference'
            font_manifest = ROOT / 'design/v5/font-provenance.json'
            if font_manifest.exists():
                expected_fonts = [Path(font['path']).name for font in json.loads(font_manifest.read_text())['fonts']]
                assert set(expected_fonts) <= set(info.get('UIAppFonts', [])), 'QA Info.plist lost production font registration'
                assert all((app / name).is_file() for name in expected_fonts), 'QA bundle lost production font resources'
                report['registeredFonts'] = expected_fonts
            # RC #8: pre-grant location so the system permission alert never
            # appears during the acceptance run (it blocked the QA environment
            # label read in dark-accessibility). Install first so the grant has
            # a bundle to attach to; a reinstall by xcodebuild preserves the
            # TCC entry (only uninstall clears it).
            command(['xcrun', 'simctl', 'install', device, app])
            command(['xcrun', 'simctl', 'privacy', device, 'grant', 'location', BUNDLE])
            sampler_stop = threading.Event()
            threading.Thread(target=_sample_loop, args=(evidence, sampler_stop), daemon=True).start()
            command(common + ['test-without-building', '-resultBundlePath', result_bundle,
                              '-only-testing:KanyuContextUITests/' + ('ProfileContextTests' if args.suite == 'profile' else 'PhysiognomyGuideTests') + '/' + method], log=evidence / 'tests.log')
            log = (evidence / 'tests.log').read_text()
            assert re.search(r'Executed 1 test, with 0 failures', log), 'Expected one actually executed acceptance test'
            assert '** TEST SUCCEEDED **' in log or '** TEST EXECUTE SUCCEEDED **' in log
            if args.suite == 'profile':
                container = Path(command(['xcrun', 'simctl', 'get_app_container', device, BUNDLE, 'data']).stdout.strip())
                people_file = container / 'Documents/people.json'
                assert people_file.is_file(), 'UI did not persist any profile lifecycle data'
                people = json.loads(people_file.read_text())
                assert people == [], 'UI deletion left profile records behind'
                shutil.copyfile(people_file, evidence / 'people-after.json')
                report['peopleAfterDeletion'] = 0
            report.update(status='success', testsExecuted=1, failures=0)
        except Exception as error:
            report['error'] = str(error)
            raise
        finally:
            try:
                sampler_stop.set()
            except NameError:
                pass
            if result_bundle.exists():
                command(['xcrun', 'xcresulttool', 'export', 'attachments', '--path', result_bundle,
                         '--output-path', evidence / 'screenshots'], check=False)
                # Keep the full result bundle: attachments alone carry no main-thread stack.
                shutil.copytree(result_bundle, evidence / 'Results.xcresult', dirs_exist_ok=True)
            else:
                report['resultBundleMissing'] = True
            # Sample the app once while it is still alive; best effort, never fails the run.
            found = command(['pgrep', '-x', 'Kanyu'], check=False)
            for pid in (found.stdout or '').split():
                if pid.isdigit():
                    command(['sample', pid, '5', '-file', str(evidence / 'main-thread-sample.txt')], check=False)
                    break
            # Preserve actual observed traits even when the frozen AX assertion fails.
            if device:
                try:
                    value = command(['xcrun', 'simctl', 'get_app_container', device, BUNDLE, 'data'], check=False)
                    receipt = Path(value.stdout.strip()) / 'tmp/context-environment-receipt.json'
                    if receipt.is_file():
                        shutil.copyfile(receipt, evidence / 'context-environment-receipt.json')
                except Exception as diagnostic_error:
                    print('Receipt diagnostic unavailable: ' + str(diagnostic_error), flush=True)
            (evidence / 'manifest.json').write_text(json.dumps(report, ensure_ascii=False, indent=2))
            (evidence / 'commit.txt').write_text(commit + '\n')
            if device:
                command(['xcrun', 'simctl', 'terminate', device, BUNDLE], check=False)
            print(json.dumps(report, ensure_ascii=False), flush=True)


if __name__ == '__main__':
    main()
