# GPT local-only AI pilot / Build 647

Base: d9f6f8bf5afe9b60dcabab7531ad98e0d9121489 (PR #148). Candidate only. No CI or release.
- Core blob 630929d8a6096cd4120238ffb53a5a41887226e2 matches the Linux Swift source actually compiled and run: 22/22 checks, zero failures. The Apple adapter/UI/XCTest have not been compiled or executed on Apple platforms.
- Existing Ask HTTP client removed. iOS 26+ FoundationModels on-device adapter gated by module import and runtime availability; no cloud fallback. iOS17 remains supported with facts-only display.
- Explicit opt-in AI and history, scoped history, stable UUID selection, shared cancellation gate, deletion hook after durable PeopleStore deletion, original v1 untouched. History excluded from current manual backup, disclosed in UI. No claim of system backup exclusion.
- First fact source is Bazi only; question relevance selection returns known IDs, never raw model output. Not free-form interpretation or prediction. Qwen/MLX runtime/download manager, other fact sources, SPM UI pilot and final device acceptance remain open.
- 179 prior contracts intact plus three exact changes; replay against historical verifier baseline matched all three changed files. New core checked by blob identity in supplementary script. Existing CI and XcodeGen unchanged.
- Revert candidate commit to restore old UI/client only if the owner explicitly reauthorizes remote transmission; old v1 preserved, v2 not visible to old builds. No actual model calls or weight downloads.
