import { LoginForm } from "@/components/login-form";

export default function LoginPage() {
  return (
    <main className="grid min-h-screen place-items-center bg-slate-50 px-4">
      <section className="w-full max-w-md rounded-3xl bg-white p-8 ring-1 ring-line">
        <p className="text-xs tracking-[0.18em] text-primary uppercase">Profi TJ</p>
        <h1 className="mt-2 text-2xl font-semibold text-navy">Вход в админку</h1>
        <p className="mt-2 text-sm text-muted">
          Демо-аккаунт уже подставлен. Код подтверждения — 1111, как в локальном OTP.
        </p>
        <div className="mt-6">
          <LoginForm />
        </div>
      </section>
    </main>
  );
}
