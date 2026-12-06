# G14-BLIND-01: custodian handoff (Muse)
Use this only after independently verifying the protocol and all sources. No actual study cases are included here.

## Intake
Keep the collection, source extracts, identity map, and answer key outside the repository. Prepare a JSON object with:
- schema: G14-custodian-collection-1
- study_id: G14-BLIND-01
- sampling_policy_ref, review_log_ref: references to private records of the selection procedure, source-quality adjudication, all exclusions and independent review.
- cases: exactly 60 independently eligible records, 40 positive and 20 negative. Each record has subject (canonical historical identity), pillars, day_master, birth_year, qiyun_year, dayun, target_year, gender, type, facts, birth_source_refs, outcome_source_refs, review.
- review: birth_time_verified, outcome_year_verified, historical_public_record, prior_subject_exclusion_reviewed, independent_review all true; negative_year_coverage_verified true for negative, null for positive.
- facts: normalized event_class/person/year per protocol; empty for negative. At least two distinct documented birth and outcome references. Source quality, independence, aliases, and year coverage need actual external review, not merely checkbox assertions.
- No G14-12, prior subjects, uncertain birth times or selectively assembled outcomes. No fabricated cases. If the population is incomplete, report counts and stop.

## Pack and commit
From the fixed checkout, run:
    python3 -I -B XuanliEngineering/Round32/A/blind/custodian_pack.py /private/collection.json /private/g14-pack
Use a new destination outside the checkout. The packer generates random opaque IDs, shuffles input order, HMACs identity tokens, generates a random salt, validates the population and writes two separate directories. Transfer **only SHARE_ONLY_THIS/** (inputs.json and manifest.json). Keep PRIVATE_DO_NOT_SHARE/ (answer-key.json and identity-index.json) and original collection private. Do not upload or zip the parent folder. Private directory permissions are restricted on POSIX but files are not encrypted. Anonymization does not guarantee that historical identities cannot be inferred from chart and year; developer must not attempt re-identification or research outcomes.
Post input SHA256 and key commitment in #20 before predictions, with the fixed commit SHA and non-identifying selection/review counts. Do not regenerate or replace the package after prediction starts. The manifest proves byte consistency only; it is not independent proof of timing or sources.

## Reveal
Developer locks predictions and posts their hash before the custodian evaluates privately. Custodian publishes aggregate results and non-identifying evidence only. Do not publish the raw answer key or source/identity mapping. All 60 synthetic fixtures in unit tests remain software tests, never real cases. v1.2/v1.3 negative results and the original R8/R9 freeze remain unchanged.
