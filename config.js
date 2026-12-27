// Configuración de Supabase para Ori Nails.
// Completá estos dos valores desde:
// Supabase Dashboard → Project Settings → API
// (La clave anon/publishable es segura en el frontend porque RLS protege la tabla `turnos`.)
window.ORI_NAILS_CONFIG = {
  supabaseUrl: 'https://skdjnklgslffhaugdqed.supabase.co',
  supabaseAnonKey: 'sb_publishable_ad8w9GB4A1ITgITbPuAblw_NmtvujUP',
  // Duraciones estimadas por defecto (en minutos) para calcular horarios disponibles
  duraciones: {
    'Semipermanente': 90,
    'Kapping': 120,
    'Soft Gel': 150,
    'Remoción de semipermanente': 30,
    'Remoción de esculpida': 45,
    'Diseños o francesitas': 30
  }
};
