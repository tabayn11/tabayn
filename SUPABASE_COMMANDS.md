# أوامر Supabase لمنصة تباين

هذا الدليل مخصص للتشغيل من جذر المستودع في PowerShell. رابط الواجهة المنشورة:

`https://tabayn11.github.io/tabayn/`

معرّف مشروع Supabase:

`ytdsrmpluvfgoragjfrk`

> لا تشغّل أي أمر `supabase db reset` يستهدف مشروعًا بعيدًا، بما في ذلك `--linked` أو `--remote` إن كان إصدار CLI لديك يدعمه. لا تستخدم `migration repair` أو `--include-all` لمعالجة اختلافات السجل قبل فهم سببها. لا ترسل كلمات مرور قاعدة البيانات أو Access Tokens أو مفاتيح `service_role`.

## 1. التحقق من المتطلبات وتسجيل الدخول

ثبّت Supabase CLI من الدليل الرسمي إذا لم يكن مثبتاً، ثم افتح PowerShell في جذر المستودع:

```powershell
supabase --version
supabase --help
supabase link --help
supabase migration list --help
supabase db push --help
supabase db query --help
supabase config validate --help
supabase functions deploy --help
supabase functions list --help
supabase secrets set --help
supabase secrets list --help
supabase issues --help
supabase login --help
supabase whoami --help
supabase projects list --help
supabase login
supabase whoami
supabase projects list
```

راجع مساعدة كل أمر مستخدم في هذا الدليل قبل تشغيله. استخدم `--remote` فقط إذا ظهر في مخرجات `--help` المحلية لذلك الأمر تحديدًا؛ لا تعتبر وجوده في مرجع عام إثباتًا لدعم إصدار CLI المثبّت. إذا لم يظهر، فتوقف وحدد صيغة الاستهداف المدعومة قبل المتابعة، ولا تحذف العلم تلقائيًا لأن ذلك قد يغيّر الوجهة. يجب أن يظهر الحساب والمشروع المطلوب ضمن المشاريع التي يمكنه الوصول إليها. لا تضع Personal Access Token في هذا الملف أو في المحادثة.

مرجع التثبيت: [دليل تثبيت Supabase CLI](https://supabase.com/docs/guides/local-development/cli/getting-started)

## 2. ربط المستودع بالمشروع وفحص الإعداد

```powershell
supabase link --project-ref ytdsrmpluvfgoragjfrk
supabase config validate
```

تأكد من أن عنوان الهدف في مخرجات الأوامر هو المشروع `ytdsrmpluvfgoragjfrk` قبل المتابعة. لا تفترض وجهة أي أمر من مجرد تنفيذ `supabase link`؛ راجع `--help` المحلي للأمر لتحديد الوجهة الافتراضية والتحقق من دعم `--remote`. الأوامر البعيدة أدناه تستخدم هذا العلم فقط إذا أكدته مساعدة الأمر في إصدار CLI المثبّت.

## 3. فحص سجل migrations والمخطط الحالي

```powershell
supabase migration list --remote
supabase db query --remote --read-only "select table_name from information_schema.tables where table_schema = 'public' and table_type = 'BASE TABLE' order by table_name;"
```

يقارن `supabase migration list` ملفات migrations المحلية بسجل migrations في قاعدة البيانات المستهدفة. بعد ربط المستودع بالمشروع، استخدمه لمراجعة الملفات المحلية مقابل سجل المشروع البعيد، وتحقق من `supabase migration list --help` في CLI المثبّت لتحديد صيغة الاستهداف؛ لا تستخدم `--remote` إلا إذا أكدته هذه المساعدة المحلية. لا تستعلم مباشرةً عن `supabase_migrations.schema_migrations` قبل وجوده. استعلام أسماء الجداول أعلاه قراءة فقط.

لا تستخدم صيغة `supabase db query --remote --read-only` إلا إذا أكدت مساعدة `supabase db query --help` المحلية دعم العلمين. إذا لم يتأكد دعم الاستهداف البعيد، استخدم SQL Editor في لوحة Supabase للاستعلامات البعيدة أدناه.

المفترض أن تكون migrations المحلية في `supabase/migrations` هي `001_initial_schema.sql` و`002_platform_access_and_results.sql`. توصي Supabase بأسماء مؤرخة من نمط `<timestamp>_<name>.sql`، بينما هذان الملفان يستخدمان بادئات قصيرة. لا تطبقهما حتى يؤكد `migration list` و`db push --dry-run` أن CLI تعرّف عليهما بالترتيب الصحيح وأن المعاينة تعرضهما فقط. إذا رفضهما CLI، أوقف العملية وراجع إعادة تسميتهما إلى أسماء مؤرخة قبل أول تطبيق؛ لا تغيّر أسماء migrations بعد تسجيلها كتطبيقات على قاعدة البيانات. الملف `supabase/verification/publishable_key_access.sql` استعلام تحقق فقط وليس migration.

إذا أظهر فحص المخطط جداول موجودة لكن سجل migrations لا يطابقها، أو أظهر `migration list` اختلافات غير مفهومة، **توقف ولا تنفذ `db push`**. لا تصلح سجل migrations يدوياً قبل أخذ نسخة احتياطية ومراجعة حالة المشروع.

## 4. معاينة التغييرات دون تطبيقها

```powershell
supabase db push --dry-run --remote
```

راجع سطر `Target` وقائمة migrations المعروضة. إذا لم يكن الهدف المشروع الصحيح، أو ظهرت ملفات غير `001` و`002`، أو كان هناك أي اختلاف عن المتوقع، أوقف العملية وراجع الحالة أولاً.

لا تشغّل `001` يدوياً على قاعدة مهيأة سابقاً. إذا كانت القاعدة جديدة ولا تحتوي مخطط المنصة، فالمتوقع تطبيق `001` ثم `002`.

## 5. تطبيق migrations بعد مراجعة المعاينة

```powershell
supabase db push --remote
```

تحقق من اسم المشروع والـmigrations في رسالة التأكيد قبل قبولها. لا تضف `--yes`؛ اترك CLI يعرض التأكيد التفاعلي.

## 6. التحقق من الجداول والدوال والسياسات

```powershell
supabase db query --remote --read-only --file supabase/verification/publishable_key_access.sql
supabase db query --remote --read-only "select email, role from public.profiles where lower(email) = 'brraa.20@gmail.com';"
```

إذا لم يكن حساب المالك مؤكداً، ادعُ `brraa.20@gmail.com` من **Authentication → Users → Invite user**، ثم أكد البريد وأعد استعلام الملف الشخصي. يجب أن يظهر الدور `owner`.

## 7. إعداد Redirect URLs

من **Authentication → URL Configuration** في لوحة Supabase:

- اجعل Site URL: `https://tabayn11.github.io/tabayn/`
- أضف الرابط نفسه إلى Redirect URLs.
- أضف `http://localhost:5500` إلى Redirect URLs فقط عند الحاجة للتطوير المحلي.

هذه الخطوة من لوحة التحكم، وليست من أوامر CLI الواردة هنا.

## 8. إعداد سر الدالة ونشرها

اضبط `APP_SITE_URL` (عنوان عام وليس مفتاحاً سرياً، لكنه يُخزّن ضمن أسرار الدالة):

```powershell
supabase secrets set APP_SITE_URL=https://tabayn11.github.io/tabayn/ --remote
supabase secrets list --remote
supabase functions deploy manage-staff --remote
supabase functions list --remote
```

تأكد من ظهور `APP_SITE_URL` في قائمة أسماء الأسرار ومن ظهور `manage-staff` ضمن الدوال المنشورة. لا تستخدم `--no-verify-jwt`؛ إعداد الدالة الحالي يتطلب التحقق من JWT.

## 9. فحص أخير

```powershell
supabase migration list --remote
supabase issues --remote --type all
```

ثم افتح الموقع وتحقق من اختفاء رسالة غياب `public.remediations`. اختبر تسجيل دخول موظفة، تحميل الأسئلة والشروحات، إرسال نتيجة طالب، وإرسال/متابعة طلب دعم.

## ما يجب إرساله للمراجع

أرسل مخرجات الأوامر التالية بعد إزالة أي بيانات شخصية أو عناوين اتصال حساسة:

- `supabase migration list --remote`
- `supabase db push --dry-run --remote`
- نتيجة استعلام أسماء جداول `public`
- نتيجة `supabase functions list --remote`
- نص أي خطأ كامل بعد حذف الرموز والمفاتيح

لا ترسل `.env` أو ملفات إعدادات تحتوي أسراراً، ولا تنسخ قيم مفاتيح API أو كلمة مرور قاعدة البيانات.

## مراجع Supabase الرسمية

- CLI: [مرجع Supabase CLI](https://supabase.com/docs/reference/cli)
- قائمة migrations: [supabase migration list](https://supabase.com/docs/reference/cli/supabase-migration-list)
- معاينة/دفع migrations: [supabase db push](https://supabase.com/docs/reference/cli/supabase-db-push)
- تنفيذ استعلام SQL: [supabase db query](https://supabase.com/docs/reference/cli/supabase-db-query)
- نشر Edge Functions: [supabase functions deploy](https://supabase.com/docs/reference/cli/supabase-functions-deploy)
- قائمة Edge Functions: [supabase functions list](https://supabase.com/docs/reference/cli/supabase-functions-list)
- أسرار الدوال: [supabase secrets set](https://supabase.com/docs/reference/cli/supabase-secrets-set)
- التحقق من إعداد CLI: [supabase config validate](https://supabase.com/docs/reference/cli/supabase-config-validate)
- فحص مشكلات المشروع: [supabase issues](https://supabase.com/docs/reference/cli/supabase-issues)
