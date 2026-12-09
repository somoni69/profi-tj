import { LoginForm } from "@/components/login-form";
import { Logo } from "@/components/Logo";

export default function LoginPage() {
  return (
    <main className="bg-blueprint grid min-h-screen place-items-center bg-white px-4">
      <section className="w-full max-w-md rounded-2xl border border-line bg-white p-6 sm:p-8">
        <Logo className="h-10 w-auto" />
        <h1 className="mt-6 text-2xl font-semibold text-navy">Вход в админку</h1>
        <p className="mt-2 text-sm text-muted">
          Введите номер администратора или модератора. Код подтверждения придёт по SMS.
        </p>
        <div className="mt-6">
          <LoginForm />
        </div>
      </section>
    </main>
  );
}
