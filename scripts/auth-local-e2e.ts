// CELEBRAH — Auth CAPTCHA E2E no Supabase local descartável.
// Usa exclusivamente a chave dummy oficial da Cloudflare e usuários sintéticos.
import { createClient } from "npm:@supabase/supabase-js@2.120.0";

const apiUrl = Deno.env.get("API_URL");
const anonKey = Deno.env.get("ANON_KEY");
const serviceRoleKey = Deno.env.get("SERVICE_ROLE_KEY");
if (!apiUrl || !anonKey || !serviceRoleKey) throw new Error("Variáveis locais ausentes.");

const captchaToken = "XXXX.DUMMY.TOKEN.XXXX";
const admin = createClient(apiUrl, serviceRoleKey, {
  auth: { persistSession: false, autoRefreshToken: false },
});
const auth = createClient(apiUrl, anonKey, {
  auth: { persistSession: false, autoRefreshToken: false },
});
let assertions = 0;
function check(condition: boolean, label: string) {
  assertions++;
  if (!condition) throw new Error(`Falha Auth E2E #${assertions}: ${label}`);
  console.log(`PASS ${label}`);
}

const ownerEmail = `auth-owner-${crypto.randomUUID()}@example.invalid`;
const ownerPassword = `AuthTest-${crypto.randomUUID()}-Aa9!`;
const signupEmail = `auth-signup-${crypto.randomUUID()}@example.invalid`;
const signupPassword = `SignupTest-${crypto.randomUUID()}-Bb8!`;
const { data: owner, error: createError } = await admin.auth.admin.createUser({
  email: ownerEmail, password: ownerPassword, email_confirm: true,
});
if (createError || !owner.user) throw new Error("Falha ao criar usuário Auth sintético.");

try {
  const blockedLogin = await auth.auth.signInWithPassword({ email: ownerEmail, password: ownerPassword });
  check(Boolean(blockedLogin.error), "login sem token CAPTCHA é rejeitado");

  const allowedLogin = await auth.auth.signInWithPassword({
    email: ownerEmail, password: ownerPassword, options: { captchaToken },
  });
  check(!allowedLogin.error && Boolean(allowedLogin.data.session), "login com token CAPTCHA de teste cria sessão");
  await auth.auth.signOut();

  const blockedSignup = await auth.auth.signUp({ email: signupEmail, password: signupPassword });
  check(Boolean(blockedSignup.error), "cadastro sem token CAPTCHA é rejeitado");

  const allowedSignup = await auth.auth.signUp({
    email: signupEmail, password: signupPassword, options: { captchaToken },
  });
  check(!allowedSignup.error && Boolean(allowedSignup.data.user), "cadastro com token CAPTCHA de teste cria identidade");

  const blockedRecovery = await auth.auth.resetPasswordForEmail(ownerEmail);
  check(Boolean(blockedRecovery.error), "solicitação de recuperação sem token CAPTCHA é rejeitada");

  console.log(`Resultado Auth CAPTCHA E2E: ${assertions}/5 verificações aprovadas.`);
} finally {
  await admin.auth.admin.deleteUser(owner.user.id);
  const { data: createdSignup } = await admin.auth.admin.listUsers({ page: 1, perPage: 1000 });
  const signupUser = createdSignup.users.find((user) => user.email === signupEmail);
  if (signupUser) await admin.auth.admin.deleteUser(signupUser.id);
}
