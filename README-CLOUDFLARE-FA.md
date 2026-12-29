# نسخه وب روی Cloudflare Pages — راهنمای قدم‌به‌قدم

نسخه وب هر دو برنامه (FarhangLex و FarhangGram) از ریپوی
**`Bothfarhangappswebside`** — یعنی همین ریپو — ساخته و روی Cloudflare Pages منتشر می‌شود.
لازم نیست ریپوی جدا بسازی و لازم نیست توکن کلادفلرت را به کسی (از جمله من) بدهی.

## چرا ساده است؟

هر دو برنامه اندروید در اصل یک WebView روی پوشه `assets/www` هستند
(`lex/app/src/main/assets/www/` و `gram/app/src/main/assets/www/`).
پس نسخه وب یعنی همان پوشه‌ها، این بار روی اینترنت:

```
/                     ← صفحه اصلی با دو آیکن (web-src/index.html)
/lex/                 ← فرهنگ‌لکس (کپیِ www لکس)
/gram/                ← فرهنگ‌گرام (کپیِ www گرم)
```

اسکریپت `scripts/build-web.sh` موقع build همین کار را می‌کند و خروجی را در `dist/`
می‌گذارد. سورس اندروید دست‌نخورده می‌ماند و پوشه `dist/` هم داخل گیت نمی‌رود
(به `.gitignore` اضافه شده).

## سورس برنامه‌ها از کجا می‌آید؟

این ریپو کد اندروید را داخل خودش ندارد؛ اسکریپت build دو حالت دارد:

1. **محلی:** اگر `lex/app/src/main/assets/www` و `gram/app/src/main/assets/www`
   داخل همین ریپو باشد، از همان‌ها استفاده می‌شود (بدون نیاز به اینترنت).
2. **واکشی از گیت‌هاب (حالت فعلی):** چون این ریپو سورس اندروید ندارد، اسکریپت
   یک snapshot دقیق را از ریپوی عمومی
   `https://github.com/eric0crowley/FarhangLex-and-FarhangGram-.git`
   می‌گیرد:

   - برنچ: `arena/f576edfe-farhanglex-and-farhanggram`
   - کامیت قفل‌شده: `ea1af766dfb88b5ea8006ceff8330cb2ed5022ae`
   - clone کم‌عمق + sparse-checkout فقط برای
     `lex/app/src/main/assets/www` ، `gram/app/src/main/assets/www`
     و پوشه‌های `mipmap-xxxhdpi` هر دو برنامه (برای آیکن‌ها)
   - خروجی موقت در `.cache/farhang-src/` می‌نشیند که در `.gitignore` است و
     هرگز commit نمی‌شود.

   بعد از واکشی، `HEAD` با همان SHA مقایسه می‌شود؛ اگر واکشی شکست بخورد یا
   SHA جور نباشد، build با خطای واضح **متوقف** می‌شود و هیچ‌وقت `dist/` خالی یا
   ناقص تحویل داده نمی‌شود.

> ریپوی `FarhangLex-and-FarhangGram-` فقط **سورس عمومیِ واکشی‌شونده در زمان build**
> است؛ این ریپو هیچ‌وقت در آن چیزی نمی‌نویسد و push نمی‌کند.

## روش انتشار: اتصال GitHub به Cloudflare Pages (بدون توکن)

1. فایل‌ها همین حالا داخل ریپوی `Bothfarhangappswebside` هستند
   (`web-src/` ، `scripts/build-web.sh` ، `wrangler.toml` ،
   `README-CLOUDFLARE-FA.md` و خطوط `/dist/` و `/.cache/` در `.gitignore`).
   کاری لازم نیست — فقط مطمئن شو برنچ push شده است.
2. وارد [داشبورد کلادفلر](https://dash.cloudflare.com) شو.
3. از منوی چپ: **Workers & Pages ← Create ← Pages ← Connect to Git**.
4. ریپوی **`Bothfarhangappswebside`** را انتخاب کن.
   (کلادفلر فقط با مجوز OAuth گیت‌هاب وصل می‌شود — هیچ API tokenای لازم نیست.)
5. تنظیمات build را این‌طور بگذار:
   - **Production branch:** همان برنچی که این فایل‌ها روی آن هستند
     (الان: `arena/a8682e5b-bothfarhangappswebside` — اگر بعداً روی `main`
     مرج کردی، `main` را انتخاب کن)
   - **Framework preset:** None
   - **Build command:** `bash scripts/build-web.sh`
   - **Build output directory:** `dist`
   - **Root directory:** خالی (ریشه ریپو)
6. **Save and Deploy** را بزن. build اول سورس برنامه‌ها را از گیت‌هاب واکشی
   می‌کند و بعد حدود ۱۵٬۸۰۰ فایل (عمدتاً صوت و تصویر لکس) را در `dist/` می‌چیند؛
   در مجموع چند دقیقه طول می‌کشد (سقف build پلن رایگان ۲۰ دقیقه است).
   خروجی موفق در لاگ build باید همین خط باشد:
   `Built dist/ : 15820 files, largest file: 3321424 bytes`
7. تمام شد! آدرس سایتت چیزی شبیه این می‌شود:
   `https://farhanglex-farhanggram.pages.dev`
   صفحه اصلی دو آیکن دارد؛ با کلیک روی هرکدام وارد برنامه‌اش می‌شوی.
   از این به بعد هر push روی آن برنچ، خودش deploy می‌شود.

### دامنه اختصاصی (اختیاری)
بعد از deploy: **Pages project ← Custom domains ← Set up a custom domain**
و دامنه‌ات را وصل کن. مراحلش خودکار است.

## تست محلی (قبل از deploy)

```bash
bash scripts/build-web.sh
python3 -m http.server 8000 --directory dist
# مرورگر: http://localhost:8000
```

## اگر روزی خواستی با Wrangler دیپلوی کنی (اختیاری)

توکن را فقط روی سیستم خودت بساز و همان‌جا استفاده کن — توی چت یا گیت نگذارش:

```bash
bash scripts/build-web.sh
npx wrangler pages deploy dist --project-name farhanglex-farhanggram
```

اگر خواستی توکن بسازی: کلادفلر ← My Profile ← API Tokens ←
Create Token ← فقط دسترسی **Account › Cloudflare Pages › Edit** برای همان اکانت،
با تاریخ انقضای کوتاه. توکن کامل (Global API Key) هرگز لازم نیست.

## در نسخه وب چه چیزهایی فرق می‌کند؟

کد برنامه‌ها از قبل برای «نبودن اندروید» آماده است (`window.AndroidBridge`
همه‌جا چک شده و fallback دارد)، پس تقریباً همه‌چیز سر جایش کار می‌کند:

- **پیشرفت و تنظیمات:** به‌جای حافظه داخلی برنامه اندروید، در
  `localStorage`/`IndexedDB` مرورگر ذخیره می‌شود؛ یعنی پیشرفت نسخه وب با
  نسخه اندروید سینک نمی‌شود و با پاک‌کردن داده مرورگر هم پاک می‌شود.
  بکاپ JSON (دانلود/واردکردن فایل) در مرورگر با دانلود و انتخاب فایل کار می‌کند.
- **صدا:** فایل‌های ضبط‌شده MP3 دقیقاً مثل قبل پخش می‌شوند؛ جاهایی که اپ
  اندروید از TTS سیستم استفاده می‌کرد، مرورگر از `speechSynthesis` خودش
  استفاده می‌کند (کیفیت صدا بسته به مرورگر/گوشی فرق دارد).
- **لرزش، تم گوشی، اشتراک‌گذاری فایل:** این‌ها قابلیت‌های اندرویدند؛ در وب یا
  بی‌صدا رد می‌شوند یا fallback مرورگر (مثل `navigator.vibrate` در اندروید)
  را دارند. چیز اضافه‌ای خراب نمی‌شود.

## محدودیت‌های پلن رایگان Cloudflare Pages (چک‌شده)

- حداکثر **۲۰٬۰۰۰ فایل** در هر deploy ← این سایت حدود **۱۵٬۸۰۰ فایل** است ✅
- حداکثر حجم هر فایل **25 MiB** ← بزرگ‌ترین فایل فعلی ~۳٫۳ مگابایت است ✅
- **۵۰۰ build در ماه** و سقف **۲۰ دقیقه** برای هر build ← کپی فایل‌ها در چند دقیقه تمام می‌شود ✅

## عیب‌یابی سریع

- **404 برای `/lex/`:** مطمئن شو Build output directory دقیقاً `dist` است و
  build command بدون خطا تمام شده (لاگ build در داشبورد).
- **صفحه سفید:** کنسول مرورگر (F12) را ببین؛ معمولاً یک فایل assign
  نشده در build است — `bash scripts/build-web.sh` را لوکال اجرا کن و خروجی‌اش را ببین.
- **تغییرات اعمال نمی‌شود:** بعد از push چند ثانیه برای deploy جدید صبر کن و
  با hard-refresh (Ctrl+Shift+R) مرورگر را تازه کن؛ فایل‌های صوت/تصویر کش خودشان را دارند.
