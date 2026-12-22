/** Вид в дверной глазок: мастер с ящиком показывает документ. */
export default function Peephole() {
  const ink = "var(--color-navy)";
  return (
    <svg
      viewBox="0 0 600 600"
      role="img"
      aria-label="Вид в дверной глазок: мастер с ящиком инструментов показывает проверенный документ"
      className="h-auto w-full"
      fill="none"
      stroke={ink}
      strokeWidth="4"
      strokeLinecap="round"
      strokeLinejoin="round"
    >
      <defs>
        <clipPath id="lens">
          <circle cx="300" cy="300" r="262" />
        </clipPath>
        <radialGradient id="lens-shade" cx="50%" cy="50%" r="50%">
          <stop offset="68%" stopColor="#17191d" stopOpacity="0" />
          <stop offset="100%" stopColor="#17191d" stopOpacity=".6" />
        </radialGradient>
      </defs>
      <circle cx="300" cy="300" r="292" fill="#5d646c" stroke="none" />
      <circle cx="300" cy="300" r="276" fill="#8f979f" stroke="none" />
      <g clipPath="url(#lens)">
        {/* Подъезд, выгнутый линзой */}
        <rect width="600" height="600" fill="#e4e9ed" stroke="none" />
        <path d="M0 0H600V120Q300 60 0 120Z" fill="#cbd4dc" />
        <path d="M0 470Q300 410 600 470V600H0Z" fill="#b4c0ca" />
        <path d="M60 456L-20 600M180 434L130 600M420 434L470 600M540 456L620 600M20 520Q300 460 580 520" stroke="#98a5b0" />
        <path d="M424 432Q440 270 420 128Q480 128 528 150Q556 290 532 452Z" fill="#c3cad1" />
        <path d="M446 180Q474 178 504 190Q512 240 510 282Q480 276 452 276Q452 228 446 180Z" />
        <circle cx="446" cy="322" r="8" fill={ink} />
        <path d="M60 170Q96 158 132 156V236Q96 240 58 250Z" fill="#fff" />
        <path d="M72 184L120 174M72 204L120 196M72 224L104 219" stroke="#98a5b0" />
        <path d="M262 74Q300 70 338 74L326 96H274Z" fill="#fff" />

        {/* Тело и комбинезон */}
        <path d="M118 600Q112 470 176 432Q232 408 262 396H338Q368 408 424 432Q488 470 482 600Z" fill="#fff" />
        <path d="M196 600V474Q196 456 214 454H386Q404 456 404 474V600Z" fill="#5d646c" />
        <path d="M214 456L234 408M386 456L366 408" strokeWidth="24" />
        <path d="M214 456L234 408M386 456L366 408" stroke="#5d646c" strokeWidth="16" />
        <circle cx="216" cy="464" r="8" fill="#fff" />
        <circle cx="384" cy="464" r="8" fill="#fff" />

        {/* Голова: линза увеличивает то, что ближе */}
        <path d="M262 376V404Q300 440 338 404V376Z" fill="#fff" />
        <path d="M196 252Q172 246 174 276Q178 306 204 304M404 252Q428 246 426 276Q422 306 396 304" fill="#fff" />
        <path d="M194 236Q190 396 300 402Q410 396 406 236Q398 150 300 148Q202 150 194 236Z" fill="#fff" />
        {/* Тоқӣ с узором */}
        <path d="M190 226Q188 128 218 112Q300 88 382 112Q412 128 410 226Q300 188 190 226Z" fill={ink} />
        <path d="M206 200Q300 166 394 200" stroke="#fff" strokeWidth="3" />
        <path d="M232 172Q222 150 240 130Q258 144 250 168M291 158Q282 134 300 116Q318 134 309 158M350 168Q342 144 360 130Q378 150 368 172" stroke="#fff" strokeWidth="3" />
        <path d="M228 254Q246 240 268 250M332 250Q354 240 372 254" strokeWidth="9" />
        <path d="M250 274V280M350 274V280" strokeWidth="13" />
        <path d="M298 276Q288 314 296 318H310" />
        <path d="M300 330Q268 322 244 346Q276 354 300 342Q324 354 356 346Q332 322 300 330Z" fill={ink} />
        <path d="M274 364Q300 380 326 364" />

        {/* Ящик с инструментами */}
        <g transform="translate(46 -56)">
          <path d="M70 660V506H196V660Z" fill="#c3cad1" />
          <path d="M108 506V478H158V506M70 544H196" />
        </g>

        {/* Рука с документом */}
        <path d="M470 600Q500 540 474 470" strokeWidth="50" />
        <path d="M470 600Q500 540 474 470" stroke="#fff" strokeWidth="42" />
        <g transform="translate(-22 6) rotate(7 440 400)">
          <rect x="366" y="336" width="156" height="112" rx="10" fill="#fff" />
          <rect x="380" y="352" width="52" height="64" rx="4" fill="#cbd4dc" />
          <circle cx="406" cy="376" r="11" fill="#fff" strokeWidth="3" />
          <path d="M388 416Q388 394 406 394Q424 394 424 416" fill="#fff" strokeWidth="3" />
          <path d="M446 360H506M446 378H494M446 396H502M380 432H470" stroke="#98a5b0" />
          <circle cx="516" cy="342" r="29" fill="#16a34a" />
          <path d="M503 343L513 353L530 332" stroke="#fff" strokeWidth="6" />
        </g>
        <path d="M430 474Q424 456 438 450L468 452Q486 458 486 480" fill="#fff" />
        <circle cx="300" cy="300" r="264" fill="url(#lens-shade)" stroke="none" />
      </g>
      <circle cx="300" cy="300" r="262" strokeWidth="6" />
      <path d="M96 218Q124 140 188 98" stroke="#fff" strokeWidth="9" opacity=".75" />
    </svg>
  );
}
