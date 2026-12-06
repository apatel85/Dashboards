# Legal drafts: notes for the lawyer

The app ships three drafts, shown in the app and stored at:

- app/assets/legal/terms.md (Terms of Use)
- app/assets/legal/privacy.md (Privacy Notice)
- app/assets/legal/disclaimers.md (Disclaimers)

They are marked DRAFT and have placeholders in square brackets: [Owner legal name or entity], [contact email], [effective date], [state or country], [county and state], [postal address if required], plus three [Confirm: ...] items about service logs and AI providers' data terms. No real contact details are in this public repository.

When the documents change in a way people must agree to again, raise kLegalVersion in app/lib/ui/legal_page.dart. The app then shows the agreement screen again.

## What the app does with data (facts for the review)

- Speech is recognised on the device (Whisper via sherpa-onnx). Dictation audio is not saved.
- History keeps raw and converted text on the device for 7 days, and can be turned off.
- Optional voice setup: the person ticks a consent box, then reads up to 20 sentences. Each recording is saved as a WAV file in the app's private folder so it can be re-checked with the bigger model. Nothing is uploaded. No voiceprint or speaker identification is made. Delete button in the setup and in Settings; uninstall removes everything.
- Optional cloud polish (off by default, consent dialog): text only goes to a Supabase Edge Function, which calls Google Gemini (free tier), with Groq and OpenRouter as backups. The function does not store text; it keeps IP addresses in memory for up to 24 hours for rate limiting.
- No accounts, analytics, ads or crash reporting.

## Laws worth a look, and how much they matter now

Today the app is used by its owner and a few people internally, so exposure is low. These matter before it is offered to the public or to customers:

- Illinois BIPA, and similar laws in Texas and Washington: cover voiceprints and other biometric identifiers. The current setup does not create a voiceprint and keeps recordings on the device, which is the safest position. A future "train a personal model" feature that uploads recordings would need a written release, a public retention and destruction policy, and care about whether the trained model counts as a biometric identifier.
- California CCPA/CPRA: applies once the business meets its thresholds. The notice already covers the rights, no sale or sharing, and categories. Voice recordings can be sensitive personal information.
- GDPR and UK GDPR: apply if offered to people in the EU or UK. Needs a lawful basis (consent for the voice setup and cloud polish), a named controller, international transfer wording for Google, Supabase, Groq and OpenRouter, and processor terms with them.
- COPPA: the terms say 18 and over; the agreement box asks the person to confirm it.
- HIPAA: the healthcare pack is a formatting aid only; the disclaimer says it does not make the app HIPAA compliant and no BAA is offered.
- AI provider terms: Gemini's free tier allows Google to use submitted text and to have it reviewed by people. A paid tier, or turning off the backups, changes what the privacy notice must say.
