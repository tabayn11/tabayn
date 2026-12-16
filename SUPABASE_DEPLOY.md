# إعداد منصة تباين ونشرها

## قاعدة البيانات

أنشئ مشروع Supabase ثم افتح SQL Editor وشغّل بالترتيب:

1. `supabase/migrations/001_initial_schema.sql`
2. `supabase/migrations/002_platform_access_and_results.sql`
3. `supabase/migrations/20261216000000_public_learning_content_read.sql`

إذا كان `001` و`002` قد طُبقا سابقًا، فلا تُعد تشغيلهما؛ طبّق migration `20261216000000` فقط لإتاحة قراءة الأسئلة والمعالجات للزوار. يحتوي `supabase/verification/publishable_key_access.sql` على استعلامات تحقق فقط؛ لا تشغّله كـmigration. صُممت `002` لتكون قابلة لإعادة التشغيل بأمان، لكن لا تُعد تشغيل `001` على قاعدة سبق تهيئتها.

## إعداد المالك الأول

قبل الدعوة، أضف رابط الموقع المنشور إلى Redirect URLs كما هو موضح أدناه. بعد تطبيق migrations، إذا لم يكن للمستخدم حساب مؤكد بالفعل، افتح **Authentication → Users → Invite user** وأرسل دعوة إلى `brraa.20@gmail.com`. بعد تأكيد البريد، تنشئ قاعدة البيانات ملف المالك تلقائيًا. إذا كان الحساب موجودًا ومؤكدًا، تنشئ migration `002` دوره. للتحقق:

إضافة Redirect URL لا تصلح أخطاء تسليم البريد. إذا رفض SMTP بيانات الاعتماد، مثل خطأ Gmail `535 5.7.8`، فأصلح إعدادات SMTP أولًا ولا تكرر الدعوة مباشرةً. بعد فشل الإرسال، افحص **Authentication → Users** لاحتمال إنشاء مستخدم غير مؤكد، وعالج حالته قبل إعادة المحاولة. لا تضع `SUPABASE_SERVICE_ROLE_KEY` في ملفات الموقع أو المستودع.

```sql
select email, role from public.profiles where lower(email) = 'brraa.20@gmail.com';
```

يجب أن تكون النتيجة `owner`. لا تنشئ الحساب من واجهة الموقع ولا تعدّل الدور يدويًا. المالك وحده يستطيع تعيين مديرات ومنح صلاحية إدارة الموظفات.

## ربط الصفحة

من **Project Settings → API** انسخ Project URL وPublishable/anon key إلى `supabase-config.js`:

```javascript
window.SUPABASE_CONFIG = {
  url: "https://PROJECT_REF.supabase.co",
  anonKey: "PUBLIC_ANON_KEY"
};
```

هذه القيم عامة للمتصفح وتبقى آمنة فقط مع سياسات RLS المطبقة. لا تضع `service_role` في ملفات الموقع أو GitHub.

## إعداد روابط المصادقة

في **Authentication → URL Configuration** اضبط Site URL وأضف إلى Redirect URLs رابط الموقع المنشور، مثل:

`https://tabayn11.github.io/tabayn/`

أضف رابط التطوير المحلي عند الحاجة. الروابط مطلوبة لقبول دعوات الموظفات ورسائل استعادة كلمة المرور.

## نشر خدمة الدعوات

ثبّت Supabase CLI، ثم اربط المشروع من مجلد المستودع:

```powershell
supabase login
supabase link --project-ref PROJECT_REF
supabase secrets set APP_SITE_URL=https://tabayn11.github.io/tabayn/
supabase functions deploy manage-staff
```

يوفر Supabase للدوال `SUPABASE_URL` و`SUPABASE_ANON_KEY` و`SUPABASE_SERVICE_ROLE_KEY` كأسرار بيئة. لا تطبعها أو تضفها إلى المستودع. بعد نشر الدالة، يرسل نموذج **صلاحيات المعلمات** دعوات Auth بالبريد؛ تختار الموظفة كلمة مرورها من رابط الدعوة. المدراء لا يستطيعون منح `manage_staff` أو تعيين مديرة.

## النشر على GitHub Pages

فعّل **Settings → Pages → Build and deployment → Source: GitHub Actions**. بعد دفع الملفات إلى `main` يبدأ workflow الحالي النشر. لا ينشر هذا التغيير تلقائيًا حتى يتم دفعه إلى المستودع.

## البيانات والصلاحيات

- تحفظ النتيجة النهائية للطالب بمعرّف محاولة فريد، وتظهر في تقريره ولوحة الموظفات المخولات.
- طلب الدعم ورقم المتابعة ينشآن في قاعدة البيانات، ورقم المتابعة عشوائي؛ تعرض المتابعة الحالة والرد عند تطابق الاسم والرقم.
- صلاحيات التقارير والأسئلة والتدخل والدعم وإدارة الموظفات مستقلة وتُفرض في RLS، لا في إخفاء عناصر الواجهة فقط.
- القراءة العامة للأسئلة والمعالجات متاحة. نتائج الطلاب وطلبات الدعم وملفات الموظفين ليست عامة.
- المفتاح القابل للنشر لا يقرأ سجلات الطلاب أو الدعم مباشرة؛ يرسل المحاولات ويستدعي إجراءات الدعم المخصصة فقط.
