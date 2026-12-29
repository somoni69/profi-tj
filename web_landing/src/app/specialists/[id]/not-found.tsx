import { ButtonLink } from "@/components/ui/Button";
import { RepairRoom } from "@/components/house/rooms";

/** Анкеты нет: ссылка с ошибкой, мастер удалён или ещё не одобрен. */
export default function SpecialistNotFound() {
  return (
    <div className="mx-auto max-w-3xl px-4 py-14 sm:px-6">
      <div className="max-w-md border-8 border-navy">
        <RepairRoom />
      </div>
      <h1 className="mt-8 text-4xl font-bold tracking-[-0.035em] text-navy">Анкета не найдена</h1>
      <p className="mt-3 max-w-xl leading-relaxed text-muted">
        Ссылка неверная или анкета сейчас не опубликована. Опишите задачу: подберём мастера и
        позвоним. Заявка бесплатная.
      </p>
      <div className="mt-8 flex flex-wrap gap-3">
        <ButtonLink href="/#request" size="lg">
          Оставить заявку
        </ButtonLink>
        <ButtonLink href="/" size="lg" variant="outline">
          На главную
        </ButtonLink>
      </div>
    </div>
  );
}
