class AppConfig {
  const AppConfig._();

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://zoykiygbdcxlveepppex.supabase.co',
  );

  // Public Supabase client anon key (never place service_role or Wayl secrets here).
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InpveWtpeWdiZGN4bHZlZXBwcGV4Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTY2MzE3MjksImV4cCI6MjExMjIwNzcyOX0.sd2Y6cJMGDiS6lS-76-ph4pSmYWF1PC3a-SdcKsbzDM',
  );

  static const String storageMedicineBucket = 'medicine-images';
  static const String paymentRedirectBaseUrl = 'https://pharmex.app/payment-return';
}
