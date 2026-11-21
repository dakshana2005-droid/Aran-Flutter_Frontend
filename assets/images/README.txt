NearFix Screenshot Assets Pack
==============================

This pack was prepared from the screenshots you uploaded in chat.

What is inside
--------------
1. screens/
   - The original full-screen PNG screenshots you shared.
2. assets/common/
   - Reusable common raster crops such as logo, avatar, bell, back button, header wave, and bottom nav.
3. assets/widgets/
   - Large cropped UI pieces such as cards, list items, banners, forms, and buttons.
4. assets/icons/
   - Cropped service icons and a few reusable icon blocks.

Important note
--------------
These files are screenshot-based raster images, not editable Flutter widgets or vector assets.
So they are useful as visual references or temporary image assets, but for a real Flutter UI
it is better to recreate most cards, buttons, forms, and icons as Flutter widgets.

Profile photo
-------------
The provider photo was extracted from the uploaded screenshots and included as raster crops.

Suggested project placement
---------------------------
If you want to use these directly in Flutter, you can copy the extracted folders under your project assets, for example:
- assets/common/
- assets/widgets/
- assets/icons/

Then register them in pubspec.yaml under flutter/assets.

Archive contents were generated automatically with manual crop boxes, so a few crops may include extra background margins.
If you want, I can help you make a second, cleaner pack for only the exact assets you choose.