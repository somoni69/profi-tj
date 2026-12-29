"use client";

import Image from "next/image";
import { useEffect, useId, useRef, useState } from "react";
import { mediaSrc } from "@/lib/media";
import type { PortfolioPhoto } from "@/lib/types";
import { Button } from "./ui";

/** Остальные открываются в просмотре: 50 анкет по 10 фото разом не грузим. */
const VISIBLE = 4;

export function Avatar({ url, name }: { url?: string | null; name: string }) {
  const src = mediaSrc(url);
  const [failed, setFailed] = useState<string | null>(null);
  if (!src || failed === src) {
    return (
      <span aria-hidden="true" className="flex h-12 w-12 shrink-0 items-center justify-center rounded-full bg-slate-100 text-base font-semibold text-muted">
        {[...name.trim()].find((char) => /\p{L}/u.test(char))?.toUpperCase() ?? "?"}
      </span>
    );
  }
  return (
    <Image
      src={src}
      alt={`Аватар: ${name}`}
      width={48}
      height={48}
      unoptimized
      onError={() => setFailed(src)}
      className="h-12 w-12 shrink-0 rounded-full object-cover"
    />
  );
}

export function PhotoGallery({ photos, name }: { photos: PortfolioPhoto[]; name: string }) {
  const [open, setOpen] = useState<number | null>(null);
  const [failed, setFailed] = useState<ReadonlySet<string>>(new Set());
  const opener = useRef<HTMLButtonElement | null>(null);
  const fail = (id: string) => setFailed((ids) => new Set(ids).add(id));
  const broken = (photo: PortfolioPhoto) => failed.has(photo.id) || mediaSrc(photo.url) === null;

  if (photos.length === 0) return <span className="text-muted">Нет</span>;
  const more = photos.length - VISIBLE;

  return (
    <>
      <ul className="flex flex-wrap justify-end gap-2 md:w-36 md:justify-start">
        {photos.slice(0, VISIBLE).map((photo, index) => (
          <li key={photo.id}>
            {broken(photo) ? (
              <span className="flex h-16 w-16 items-center justify-center rounded-lg bg-slate-100 p-1 text-center text-xs text-muted">
                Не откры&shy;лось
              </span>
            ) : (
              <button
                type="button"
                aria-label={`Увеличить фото ${index + 1} из ${photos.length}: ${name}`}
                aria-haspopup="dialog"
                onClick={(event) => {
                  opener.current = event.currentTarget;
                  setOpen(index);
                }}
                className="block overflow-hidden rounded-lg ring-1 ring-line hover:ring-2 hover:ring-primary"
              >
                <Image
                  src={mediaSrc(photo.url) ?? ""}
                  alt={`${name}: работа ${index + 1}`}
                  width={64}
                  height={64}
                  unoptimized
                  onError={() => fail(photo.id)}
                  className="h-16 w-16 object-cover"
                />
              </button>
            )}
          </li>
        ))}
      </ul>
      {more > 0 ? (
        <button
          type="button"
          aria-haspopup="dialog"
          onClick={(event) => {
            opener.current = event.currentTarget;
            setOpen(VISIBLE);
          }}
          className="mt-1 min-h-11 text-sm font-semibold text-primary hover:underline md:min-h-0"
        >
          Ещё фото: {more}
        </button>
      ) : null}
      {open !== null ? (
        <PhotoDialog
          photos={photos}
          name={name}
          index={Math.min(open, photos.length - 1)}
          broken={broken}
          onFail={fail}
          onIndex={setOpen}
          onClose={() => {
            setOpen(null);
            opener.current?.focus();
          }}
        />
      ) : null}
    </>
  );
}

function PhotoDialog({
  photos,
  name,
  index,
  broken,
  onFail,
  onIndex,
  onClose,
}: {
  photos: PortfolioPhoto[];
  name: string;
  index: number;
  broken: (photo: PortfolioPhoto) => boolean;
  onFail: (id: string) => void;
  onIndex: (index: number) => void;
  onClose: () => void;
}) {
  const dialog = useRef<HTMLDialogElement>(null);
  const titleId = useId();
  const photo = photos[index];
  const step = (by: number) => onIndex((index + by + photos.length) % photos.length);

  // Модальный <dialog> сам держит фокус внутри и закрывается по Escape.
  useEffect(() => {
    const node = dialog.current;
    if (node && !node.open) node.showModal();
  }, []);

  return (
    <dialog
      ref={dialog}
      aria-labelledby={titleId}
      onClose={onClose}
      onClick={(event) => {
        if (event.target === event.currentTarget) event.currentTarget.close();
      }}
      onKeyDown={(event) => {
        if (photos.length < 2) return;
        if (event.key === "ArrowRight") step(1);
        if (event.key === "ArrowLeft") step(-1);
      }}
      className="m-auto w-[calc(100%-1.5rem)] max-w-3xl rounded-2xl bg-white p-0 text-left text-navy backdrop:bg-navy/70"
    >
      <div className="p-4">
        <div className="mb-3 flex items-center justify-between gap-3">
          <h2 id={titleId} aria-live="polite" className="min-w-0 text-sm font-semibold break-words">
            {name}: фото {index + 1} из {photos.length}
          </h2>
          <Button tone="ghost" onClick={() => dialog.current?.close()}>Закрыть</Button>
        </div>
        {broken(photo) ? (
          <p className="rounded-lg bg-slate-100 px-4 py-16 text-center text-sm text-muted">Фото не открылось.</p>
        ) : (
          <Image
            key={photo.id}
            src={mediaSrc(photo.url) ?? ""}
            alt={`${name}: работа ${index + 1}, крупно`}
            width={1200}
            height={900}
            unoptimized
            onError={() => onFail(photo.id)}
            className="h-[65dvh] w-full rounded-lg bg-slate-100 object-contain"
          />
        )}
        {photos.length > 1 ? (
          <div className="mt-3 flex justify-between gap-2">
            <Button tone="ghost" ariaLabel="Предыдущее фото" onClick={() => step(-1)}>Назад</Button>
            <Button tone="ghost" ariaLabel="Следующее фото" onClick={() => step(1)}>Вперёд</Button>
          </div>
        ) : null}
      </div>
    </dialog>
  );
}
