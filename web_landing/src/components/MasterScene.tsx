import UstoHead from "@/components/UstoHead";

/** Те же жалобы, что в доме на главной: теперь они сами летят к мастеру. */
const CALLS = [
  { text: "Кран течёт", place: "left-0 top-[16%]", delay: "0s" },
  { text: "Не холодит", place: "left-[5%] top-[46%]", delay: "-1.6s" },
  { text: "Искрит", place: "right-[7%] top-[2%]", delay: "-0.8s" },
  { text: "Полка упала", place: "right-0 top-[27%]", delay: "-2.4s" },
];

export default function MasterScene() {
  return (
    <div aria-hidden="true" className="relative mx-auto w-full max-w-[40rem]">
      <svg
        viewBox="0 60 720 500"
        fill="none"
        stroke="var(--color-navy)"
        strokeWidth="4"
        strokeLinecap="round"
        strokeLinejoin="round"
        className="block h-auto w-full"
      >
        {/* Следы, по которым прилетели заявки */}
        <path d="M150 178Q210 176 236 214M172 326Q214 322 244 334M560 108Q520 128 498 172M548 236Q520 240 500 258" stroke="#8f979f" strokeDasharray="1 13" />
        <g transform="translate(66 0)">
          {/* Ящик с инструментами */}
          <path d="M20 566V456H170V566Z" fill="#c3cad1" />
          <path d="M62 456V424H128V456M20 498H170M84 490H106V508H84Z" />
          <path d="M44 456L36 414H54L52 456M142 456V408" strokeWidth="6" />
          {/* Плечи, рука на ящике, комбинезон */}
          <path d="M112 566Q116 470 178 432Q232 408 262 396H338Q368 408 424 432Q470 456 480 520L484 566Z" fill="#fff" />
          <path d="M196 566V474Q196 456 214 454H386Q404 456 404 474V566Z" fill="#5d646c" />
          <path d="M214 456L234 408M386 456L366 408" strokeWidth="24" />
          <path d="M214 456L234 408M386 456L366 408" stroke="#5d646c" strokeWidth="16" />
          <circle cx="216" cy="464" r="8" fill="#fff" />
          <circle cx="384" cy="464" r="8" fill="#fff" />
          <path d="M254 500H346V566M254 500V566" />
          <UstoHead />
          {/* Поднятая рука с ключом */}
          <path d="M452 566Q520 520 516 436" strokeWidth="56" />
          <path d="M452 566Q520 520 516 436" stroke="#fff" strokeWidth="48" />
          <path d="M504 420V322Q478 310 480 280Q482 260 498 250V284L518 294L538 284V250Q556 262 556 284Q556 310 532 322V420Z" fill="#9aa2ab" />
          <path d="M486 436Q480 404 500 398H538Q556 404 550 438Q540 456 516 456Q494 456 486 436Z" fill="#fff" />
          <path d="M490 418H548M490 434H546" strokeWidth="3" />
        </g>
      </svg>
      {CALLS.map((call) => (
        <span
          key={call.text}
          style={{ animationDelay: call.delay }}
          className={`hover-tag absolute flex items-center gap-2 whitespace-nowrap rounded-lg border-2 border-navy bg-white px-2.5 py-1 text-sm font-semibold text-navy sm:border-[3px] sm:px-3.5 sm:py-2 sm:text-lg ${call.place}`}
        >
          <span className="h-2 w-2 rounded-full bg-primary sm:h-2.5 sm:w-2.5" />
          {call.text}
        </span>
      ))}
    </div>
  );
}
