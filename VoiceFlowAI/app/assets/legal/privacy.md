# Privacy Notice

DRAFT for legal review. Not yet reviewed by a lawyer. Version 1, effective [effective date].

This notice explains what VoiceFlow handles, where it goes and how to delete it. [Owner legal name or entity] ("we") makes the app. Contact: [contact email].

## The short version

- Dictation runs on your device. Your voice is not sent anywhere.
- We have no accounts, analytics, advertising or crash reporting, and we do not sell or share your personal information.
- Text leaves your device only if you turn on cloud polish.

## What stays on your device

- Audio while you dictate: processed in memory and discarded. It is not saved.
- History: what was heard and the converted text, kept for 7 days so you can recover it. You can turn History off or clear it on the History page.
- Settings, your dictionary and word fixes, and any packs you import.
- Quick voice setup recordings (only if you do the setup): one short recording per sentence you read, saved in the app's private folder so you can re-check them with the more accurate model. You can delete them at any time in Settings > Voice and accuracy. Uninstalling the app deletes them too.

## What leaves your device

- Speech model downloads come from GitHub. GitHub sees your IP address, as with any download.
- Cloud polish, only after you turn it on and agree: the dictated text (never audio) is sent to a server function run for this app, hosted by Supabase, which passes it to Google Gemini and returns a tidier version. If Gemini is busy, the same text may go to a backup AI service (Groq or OpenRouter). If you turn on masking, names, numbers and similar details are replaced before sending. Cloud polish is never used while a pack that keeps data on the device is on.
- The function does not store your text. To stop abuse it keeps your IP address in memory for up to 24 hours to count requests. Supabase, as the host, may keep its own technical request logs. [Confirm: what Supabase's function logs contain and how long they are kept on this plan.]
- On Google's free Gemini tier, Google's terms allow submitted text to be used to improve its products and to be read by people. The backup services have their own terms. [Confirm: the current data-use terms of each AI service the function calls.]

## Voice recordings and biometric information

- The voice setup uses your recordings only to measure how accurately the app hears you and to suggest spellings for words it gets wrong. This happens on your device.
- We do not create a voiceprint, identify you by your voice, or upload these recordings.
- We ask for your consent on the setup screen before recording. You can skip the setup and use the app without it.
- If a future version offers training a personal model on your recordings, it will be a separate opt-in that explains what is uploaded, who processes it, how long it is kept and how to delete it, and it will ask for your written consent first.

## Your choices and rights

- You control the data on your device: clear History, delete voice setup recordings, remove word fixes, turn off cloud polish, or uninstall the app.
- Depending on where you live (for example California under the CCPA/CPRA, or the EU and UK under the GDPR), you may have rights to know, access, correct or delete personal information and to object to processing. We do not hold your dictations on our servers, but you can contact us at [contact email] with any request and we will answer within the time the law requires.
- We do not sell or share personal information for cross-context behavioural advertising.

## Children

VoiceFlow is not meant for anyone under 18, and we do not knowingly collect information from children.

## Security

Recordings and history stay in the app's private storage on your device. Cloud polish traffic is encrypted in transit (HTTPS). No method of storage or transmission is completely secure.

## Changes

If we change this notice in a way that matters, the app will show the new version and ask you to agree again.

## Contact

[Owner legal name or entity], [contact email], [postal address if required].
