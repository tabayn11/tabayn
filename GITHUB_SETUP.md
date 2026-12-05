# ربط الموقع وGitHub وGitHub Pages

## الخطوة 1: تصحيح عنوان المستودع
استبدل عنوان Remote بعنوان المستودع الحقيقي:

```bash
git remote set-url origin https://github.com/USERNAME/REPOSITORY.git
```

## الخطوة 2: حفظ ونقل التعديلات
```bash
git add .
git add -A
git commit -m "Update Tibyan platform"
git push -u origin main
```

بعد دفع الفرع `main`، ينشر workflow الموجود في `.github/workflows/deploy.yml` الموقع إلى GitHub Pages تلقائيًا.

## الخطوة 3: تفعيل GitHub Pages
من المستودع، افتح Settings > Pages، واختر Source: GitHub Actions.

## ربط Supabase
املأ القيم العامة في `supabase-config.js`:

```javascript
window.SUPABASE_CONFIG = {
  url: "https://PROJECT_REF.supabase.co",
  anonKey: "PUBLIC_ANON_KEY"
};
```

لا تضع Service Role Key في أي ملف داخل GitHub.
