/// Supabase холболт. Supabase → Project Settings → API Keys хэсгээс авна.
///
/// Эдгээр хоёр утга нууц биш: өгөгдлийг supabase/schema.sql доторх дүрмүүд хамгаална.
/// `sb_secret_...` эсвэл `service_role` түлхүүрийг ЭНД ХЭЗЭЭ Ч бүү тавь.
///
/// Хоосон үед апп өмнөх шигээ зөвхөн энэ төхөөрөмж дээр (сервергүй) ажиллана.
const supabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://wriwjllqftbajnlgoutl.supabase.co',
);
const supabaseKey = String.fromEnvironment(
  'SUPABASE_KEY',
  defaultValue: 'sb_publishable_S8_7zccdNk30vaF1ehZCbw_5JZ8XIjm',
);
