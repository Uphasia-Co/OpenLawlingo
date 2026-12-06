# Credits and third-party licences

The code in this repository is licensed under FSL-1.1-ALv2 (see `LICENSE.md`). These parts keep their own terms:

| Part | Where | Licence |
|---|---|---|
| Sarabun font (Cadson Demak) | `apps/mobile/assets/fonts/` | SIL Open Font License 1.1, see `apps/mobile/assets/fonts/OFL.txt` |
| Flutter and Dart packages | `apps/mobile/pubspec.yaml` | each package's own licence (shown in the app under Licences) |
| Gemma 4 E2B (Google), on-device model | **not in this repository**; downloaded at build time from Hugging Face (`litert-community/gemma-4-E2B-it-litert-lm`) | Apache 2.0, per the model card. Check the model card before you redistribute it. |
| Claude (Anthropic), cloud model | called only from the private backend; not part of this code | Anthropic's terms apply to whoever runs the backend |

## Content

- Statute text: ประมวลกฎหมายแพ่งและพาณิชย์ (Thai Civil and Commercial Code), from the Office of the Council of State (krisdika.go.th). Thai statutes are not protected by copyright (Copyright Act B.E. 2537, section 7).
- The sample pack in `apps/mobile/assets/content/` quotes only statute text. The full question bank, teaching notes and AI prompts used by the released app are not part of this repository.

## Names and artwork

"ลอว์ลิง", "OpenLawlingo", the monkey mascot and the app icon identify the released app. The licence covers the code; it does not let you use these names or artwork to brand your own product.
