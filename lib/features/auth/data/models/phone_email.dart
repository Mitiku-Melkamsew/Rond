/// AUTH-1: Supabase Auth needs an email; we derive one from the phone number. Users never see it.
/// Must match the backend create-user function (authEmail).
String phoneToEmail(String phone) =>
    '${phone.replaceAll(RegExp(r'\D'), '')}@rond.local';
