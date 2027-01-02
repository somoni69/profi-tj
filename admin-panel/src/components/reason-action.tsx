"use client";

import { useId, useRef, useState } from "react";
import { Button } from "./ui";

/** Отказ с обязательной причиной: её увидит человек, которому отказали. */
export function ReasonAction({
  label,
  button,
  question,
  disabled,
  onSubmit,
}: {
  label: string;
  button: string;
  question: string;
  disabled: boolean;
  onSubmit: (reason: string) => void;
}) {
  const [reason, setReason] = useState("");
  const [missing, setMissing] = useState(false);
  const inputRef = useRef<HTMLInputElement>(null);
  const errorId = useId();

  return (
    <div className="flex w-full flex-col items-stretch gap-2">
      <label className="block w-full text-left text-xs text-muted md:max-w-xs">
        {label}
        <input
          ref={inputRef}
          value={reason}
          maxLength={500}
          aria-invalid={missing || undefined}
          aria-describedby={missing ? errorId : undefined}
          onChange={(event) => {
            setReason(event.target.value);
            setMissing(false);
          }}
          className="mt-1 w-full rounded-lg border border-line px-2 py-2 text-base text-navy md:text-sm"
        />
      </label>
      <Button
        tone="danger"
        disabled={disabled}
        onClick={() => {
          const trimmed = reason.trim();
          if (!trimmed) {
            setMissing(true);
            inputRef.current?.focus();
            return;
          }
          if (window.confirm(question)) onSubmit(trimmed);
        }}
      >
        {button}
      </Button>
      {missing ? <p id={errorId} role="alert" className="text-xs text-danger-text">Напишите причину.</p> : null}
    </div>
  );
}
