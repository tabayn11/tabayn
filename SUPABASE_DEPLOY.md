# نشر منصة تباين على Supabase

## 1. إنشاء المشروع
1. أنشئ مشروعًا جديدًا من Supabase Dashboard.
2. افتح SQL Editor ونفّذ ملف `supabase/migrations/001_initial_schema.sql`.
3. انسخ Project URL وAnon Public Key من Settings > API.

## 2. ربط الصفحة
انسخ `.env.example` إلى إعدادات الاستضافة وحدد:
- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`

للاختبار المحلي والنشر، افتح ملف `supabase-config.js` وأضف المشروع وAnon Key مباشرةً داخل `window.SUPABASE_CONFIG`.

## 3. إنشاء حساب المعلمة
أنشئ المستخدم من Supabase Authentication، ثم أضف صفًا في جدول `profiles` بالمعرّف نفسه والدور `owner` أو `director` أو `teacher`.

```sql
insert into public.profiles (id, full_name, role)
values ('USER_UUID', 'اسم المعلمة', 'teacher');
```

## 4. نشر الواجهة
الواجهة ثابتة ويمكن نشرها على Supabase Hosting أو أي استضافة ملفات ثابتة.

## ملاحظات الأمان
- استخدم Anon Key فقط في المتصفح؛ لا تضع Service Role Key في الصفحة.
- سياسات RLS تتيح الدعم والنتائج العامة وفق الإعداد الحالي، ويجب تضييق وصول النتائج وطلبات الدعم قبل الإنتاج.
