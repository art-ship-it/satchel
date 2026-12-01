# Troubleshooting

## macOS will not open Satchel
The app is signed ad hoc and not notarised. Either install with the one-line command in the README, or open **System Settings > Privacy & Security** after the first attempt and click **Open Anyway**.

## Setup cannot use my drive
- Make sure the drive is unlocked and mounted, and not read-only.
- Use APFS or Mac OS Extended. Drives formatted exFAT or FAT often cause problems.
- Pick a folder on the Mac instead to test.

## The engine download fails
Check your internet connection and try again. Corporate or school networks sometimes block GitHub downloads; try another network.

## "Checksum does not match"
The download was damaged or interrupted. Press the button again to download it afresh.

## No model is listed
Open **Settings > AI models** and press **Test / start engine**. If the list is still empty, install a model from the suggestions below it.

## It is slow or the Mac gets hot
- Use a smaller model (about 3 to 4 billion parameters on 8 GB)
- Quit memory-hungry apps
- Keep your folder on an SSD, not a slow USB stick
- Turn off the natural voice if you do not need it

## Dictation does not work
Allow Microphone and Speech Recognition for Satchel in **System Settings > Privacy & Security**.

## Pictures do not appear
Satchel needs the Draw Things app open, with a model downloaded and its API server switched on (HTTP, port 7860). Then choose **Draw Things app** under **Settings > AI models > Picture maker**.

## Calendar or Mail actions do nothing
Turn on Actions in Settings and allow Calendar and Automation access when macOS asks. Satchel shows an approval prompt before it changes anything.

## Start again
Quit Satchel and delete the file `Configuration/.setup-complete` in your Satchel Data folder. The setup will run again without deleting your chats.
