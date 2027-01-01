# API-контракт v1 — Profi TJ (единый для backend / web / flutter)

Базовый URL: `{API}/api/v1`. Ответы — JSON. Успех: ресурс/коллекция в поле `data` (Laravel API Resources). Ошибка: `{"message": "...", "errors": {...}}`. Коды: 401 неавторизован, 403 запрещено, 404 не найдено, 422 валидация, 429 rate limit. Блокировка или удаление аккаунта — тоже 403, но с машинным кодом `errors.code = "account_blocked"` и `message`: «Аккаунт заблокирован.» Обычный 403 (нет прав, мастер не активирован) этого кода не содержит. Клиент по `account_blocked` сбрасывает сессию так же, как по 401.

> **Временный бесплатный режим (с 02.01.2027):** все сервисы бесплатные для клиентов и мастеров. Маршруты `/plans`, `/purchases`, `/admin/purchases*` отключены (404). `POST /orders/{id}/bids` не списывает отклики. `POST /chats` открывает прямой чат с опубликованным мастером бесплатно (404 для скрытого мастера, 422 для самого себя).

Auth: `Authorization: Bearer {sanctum_token}`. Гостевые эндпоинты помечены `public`.
Деньги — строки decimal `"5.00"` (TJS). ID — UUID v7 строки. Даты — ISO 8601. Локаль: заголовок `Accept-Language: ru|tg` (ответы каталога содержат оба имени `name_ru`/`name_tg`).

## Auth (модуль Auth)

- `POST /auth/send-otp` public — `{phone: "+992XXXXXXXXX"}` → `202 {data: {channel: "telegram"|"sms", expires_in: 300, retry_after: 60}}`. Rate limit: 1/60с и 5/сутки на **номер**, 5/мин и 100/сутки на **IP**, 2000/сутки на весь сервис → 429 (счётчики живут в кэше). Если отправить код нечем (нет ключей Telegram Gateway и OsonSMS или шлюз отказал, а SMS не настроены) — **503** с `errors.code = "otp_unavailable"`, суточные лимиты не тратятся. В `local`/`testing` код всегда `1111`.
- `POST /auth/verify-otp` public — `{phone, code}` → `200 {data: {token, user: UserResource, is_new_user: bool}}`. Создаёт user.
- `GET /auth/me` → UserResource.
- `GET /user` — алиас `GET /auth/me` (тот же `UserResource`, `auth:sanctum`, ответ идентичен). Оставлен для клиентов, которые зовут профиль по короткому пути. Поля `is_admin` в ответе нет — ни в корне, ни в `data`; отдаются только поля `UserResource`. Раньше маршрут был вне контракта — теперь задокументирован.
- `PATCH /auth/role` — `{active_role: "client"|"specialist"}` → UserResource. Первая активация specialist: `is_specialist_activated=true`, создаёт specialist_profile, который ждёт одобрения. Деньги при активации не начисляются. Приветственный бонус (в том числе 100 сомони) не существует: ни регистрация, ни активация, ни админка его не начисляют.
- `PATCH /auth/fcm-token` — `{fcm_token: string}` → 204; `{fcm_token: null}` → 204 — очистка токена (клиент шлёт при logout, пока access token ещё жив). Отсутствующий ключ `fcm_token` — 422. Токен принадлежит устройству: у другого аккаунта с тем же токеном он стирается, push получает тот, кто вошёл последним. Лимит `auth-update`.
- `PATCH /auth/profile` — `{name: string 2–120}` → UserResource. При входе по OTP имя — «Пользователь»; здесь человек задаёт своё. Пять и более цифр в имени → 422 (`errors.name`): телефон в имени обходил бы платное открытие контакта. Лимит `auth-update`.
- `PATCH /auth/locale` — `{locale: "ru"|"tg"}` → UserResource (смена локали после регистрации).
- `POST /auth/logout` → 204 (удаляет текущий токен).
- `DELETE /auth/account` → 204. Анонимизация: phone/name/avatar → null/«Удалённый аккаунт», status=deleted, токены удаляются, KYC-фото удаляются из S3. Заказы/отзывы обезличиваются.

`UserResource`: `{id, phone, name, avatar_url, city_id, active_role, is_specialist_activated, locale, status, created_at}`.

## Catalog (public)

- `GET /catalog/categories` → дерево: `[{id, parent_id, slug, name_ru, name_tg, icon_svg, sort_order, children: [...]}]` (только is_active).
- `GET /catalog/cities` → `[{id, slug, name_ru, name_tg, center_lat, center_lng, districts: [{id, name_ru, name_tg}]}]`.

## Specialist

- `POST /leads` public — предрегистрация мастера с лендинга: `{name, phone: "+992XXXXXXXXX", city_slug, category_slug, experience_years?, comment?}` → `201 {data: {id, status: "new"}}`. Хранится в `master_leads`, модерация в админке. Rate limit 5/сутки на IP **и** 3/сутки на телефон (ключ — нормализованный `+992XXXXXXXXX`), поэтому подмена `X-Forwarded-For` квоту не обходит; лимиты считают каждую попытку. Повтор той же анкеты (те же телефон, имя, город и категория за сутки) возвращает `201` с id уже созданной заявки — в очереди модератора дублей не появляется.
- `GET /specialists` public — фильтры `category_id, city_id, lat, lng, radius_km, q, sort=rating|experience` → пагинированный список SpecialistCardResource `{id(user_id), name, avatar_url, bio, experience_years, is_verified_passport, rating_avg, reviews_count, completed_orders_count, is_available, city: {id,slug,name_ru,name_tg}|null, services: [{category_id, category_slug, price_from_tjs, price_unit}], distance_km?}`. Района у мастера в схеме нет, поэтому `district_id` не поддерживается и отвечает **422 (`errors.district_id`)** — раньше он молча игнорировался и клиент получал неотфильтрованный список. Район уточняйте через `lat`/`lng` + `radius_km`.
- `GET /specialists/{userId}` public → полный профиль + services + portfolio `[{id, url}]` + последние reviews. `base_latitude`/`base_longitude` в публичном ответе нет (дом мастера). Свои координаты — только `GET /specialist/profile`. `distance_km` в списке — целые километры.
- Клиенты видят только одобренных мастеров: `GET /specialists`, `GET /specialists/{userId}`, `GET /specialists/{userId}/reviews` и рассылка новых заказов остальных не отдают (404).
- `GET /specialist/profile` (specialist) → свой профиль и `approval_status: pending|approved|declined`, `decline_reason`. Отклонённая анкета возвращается на проверку (`pending`), когда мастер сохраняет профиль, добавляет или удаляет услугу или фото портфолио, меняет имя (`PATCH /auth/profile`). То же имя или правка Instagram и Telegram её не возвращают; одобренная анкета остаётся одобренной.
- `PUT /specialist/profile` — `{bio, experience_years, base_latitude, base_longitude, service_radius_km, is_available, city_id}` → профиль.
- `GET /specialist/socials`, `PUT /specialist/socials` (активированный мастер, иначе 403; 20/мин на пользователя) → `{data: {instagram: string|null, telegram: string|null, verified: bool, revoked_reason: string|null}}`. Тело `PUT`: `instagram` и `telegram`, оба ключа обязательны, значение может быть `null`. Принимаются `name`, `@name` и ссылка на профиль (`instagram.com/name`, `t.me/name`), хранится только имя в нижнем регистре: Instagram — 1–30 символов `[a-z0-9._]`, Telegram — 5–32 символа `[a-z0-9_]`, первая буква. Иначе 422 на этом поле. Имена видят только сам мастер и admin; в публичных ответах, откликах, заказах и чате их нет.
- `is_verified_passport` (бейдж «Проверено», имя поля осталось прежним) — `true`, пока указано хотя бы одно имя и админ не отозвал бейдж. Убрал оба — бейдж снят. После отзыва смена имён бейдж не возвращает, это делает только админ. Бейджи, выданные раньше по паспорту, остаются, пока мастер ничего не менял.
- `POST /specialist/services` — `{category_id, price_from_tjs, price_unit: project|hour|m2|item, comment?}`; `DELETE /specialist/services/{id}`.
- `POST /specialist/portfolio` multipart `photos[]` (до 10, jpeg/png/webp ≤5MB) → `[{id, url}]` (public_media). `DELETE /specialist/portfolio/{id}`.

## Verification

Паспорт и селфи больше не принимаются, маршрутов `/verification/*` нет: бейдж «Проверено» даёт `PUT /specialist/socials`. Старые фото лежат в `private_kyc` и удаляются вместе с аккаунтом.

## Orders

- `POST /requests` public — заявка заказчика с сайта без регистрации: `{phone: "+992XXXXXXXXX", city_slug, category_slug, description: 5–1000}` → `201 {data: {id, status: "new"}}`. Хранится в `client_requests`, это **не** заказ: телефон не подтверждён, мастерам не рассылается, разбирает администратор в панели. Лимит 5/сутки на телефон и 100/сутки на IP (сайт шлёт заявки со своего сервера, поэтому IP у разных заказчиков может совпадать). Повтор той же заявки за сутки не создаёт дубль: возвращаются id и текущий статус уже созданной (`new` или `contacted`), попытка в лимит засчитывается.

- `POST /orders` (client) — `{category_id, city_id, district_id?, title ≤200, description, budget_tjs?, address_text?, latitude?, longitude?, desired_date?, urgency: urgent|today|flexible, attachments?: multipart photos[] до 5}` → OrderResource, status=published. Событие OrderPublished → job матчинга (category+city, гео-радиус) → push мастерам. Заголовок `Idempotency-Key` (необязательный, 8–80 `[A-Za-z0-9._:-]`): тот же ключ и то же тело возвращают **тот же заказ** (`Idempotent-Replay: true`) — обрыв ответа не создаёт второй заказ; тот же ключ с другим телом — 422 (`errors.Idempotency-Key`). Без заголовка ответ несёт `Idempotent-Replay: false`. Фото в отпечаток запроса не входят: при повторе заказ не создаётся заново и фото второй раз не загружаются. `desired_date` раньше вчерашнего дня (UTC) — 422 (`errors.desired_date`).
- `GET /orders/my` (client) → пагинация своих заказов.
- `GET /orders/feed` (specialist) — фильтры `category_id?, city_id?, district_id?, lat?, lng?, radius_km?` → пагинированные опубликованные заказы, подходящие по услугам мастера; OrderCardResource `{id, title, description, budget_tjs, category: {id,name_ru,name_tg}, city, district?, address_text?, desired_date?, urgency, bids_count, created_at, client: {name}, my_bid_status}` (телефон клиента скрыт). `my_bid_status` — статус отклика самого мастера на этот заказ (`sent|viewed_by_client|contacts_exchanged|accepted|rejected|refunded`) или `null`, если он не откликался; чужие отклики не раскрываются.
- `GET /orders/{id}` → OrderResource (client-владелец видит bids; специалист видит заказ без контактов клиента до обмена). Владельцу дополнительно `has_review: bool` — оставлен ли отзыв по заказу (то же поле в ответе завершения заказа; специалисту и в списках его нет). Специалисту дополнительно `my_bid_status: string|null` — как в ленте; владельцу это поле не отдаётся. Специалист без своего отклика видит только опубликованный заказ своей категории, иначе 404.
- `POST /orders/{id}/bids` (specialist) — `{proposed_price_tjs?, message}` → BidResource. Списывает один отклик из пакета и открывает чат. С действующим тарифом компании не списывает. 402 — откликов нет, 403 — анкета не одобрена. Потраченный отклик не возвращается.
- `GET /orders/{id}/bids` (client-владелец) → `[{id, specialist: SpecialistCardResource, proposed_price_tjs, message, status, created_at, specialist_phone?}]`. `specialist_phone` — только при status `contacts_exchanged|accepted` (телефон мастера клиенту после обмена). Пагинация (20 на страницу). GET больше **не** меняет статус откликов: отметка «клиент просмотрел» — отдельным `POST /orders/{id}/bids/viewed` (владелец заказа, идемпотентно, ответ `{data: {viewed: N}}`). Не-владельцу (в том числе мастеру) — **404**, а не 403: по коду нельзя узнать, существует ли заказ.
- `GET /bids/my` (specialist) → свои отклики с заказом: `order` — OrderCardResource + `status` заказа (`published|in_progress|completed|cancelled`), без `my_bid_status` (статус отклика — в самом отклике).
- `POST /orders/{id}/choose` (client) — `{bid_id}` → заказ in_progress, chosen_specialist_id, bid accepted, остальные rejected, пуш мастеру. Выбор открывает контакты, с мастера ничего не списывается.
- `POST /orders/{id}/complete` (client) — `{rating: 1..5, comment?}` → completed, отзыв сохраняется вместе с завершением, completed_orders_count++ мастера. Без `rating` — 422, заказ остаётся в работе.
- `POST /orders/{id}/cancel` (client) → cancelled. Статусы откликов не меняются, потраченные отклики не возвращаются.
- Push по заказу: при отмене (клиентом, админом, автоотменой) — откликнувшимся и выбранному мастерам, `data.type = "order_cancelled"`; при завершении — выбранному мастеру, `data.type = "order_completed"`; в `data` есть `order_id`. Заказы заблокированных и удалённых клиентов не попадают в ленту и не принимают отклики (422 `errors.order`); отклик заблокированного или удалённого мастера нельзя выбрать и открыть по нему контакт (422 `errors.bid_id`).
- Брошенный заказ: published без выбранного мастера дольше `ORDER_STALE_AFTER_DAYS` (по умолчанию 7) дней отменяется сам (`orders:cancel-stale`, ежечасно); клиенту — push `order_expired`.

`OrderResource` (владелец): всё из OrderCard + `status, chosen_specialist_id, client_id, attachments: [{id,url}], location, bids_count`. `client_id` — UUID владельца, чтобы клиент распознал свой заказ. `location` (точка) — только владельцу и мастеру после обмена контактами. `client_id` и `attachments` — **только владельцу и мастеру после обмена контактами**: мастеру до обмена они не отдаются (иначе UUID клиента связывает его заказы между мастерами, а фото проблемы видны до оплаты открытия контакта).

## Billing

Деньги приходят переводом по реквизитам (`PAYMENT_DETAILS`), оплату подтверждает админ в панели.

- `GET /plans` public → `{data: {chat_price_tjs: "5.00", payments_enabled, plans: [{code, name_ru, name_tg, responses, price_tjs}]}}`. Пакеты: `usto` 10 откликов за 100, `usto_plus` 15 за 150, `usto_pro` 30 за 250 сомони.
- `GET /purchases` → `{data: {responses_left, company_until, payment_details, purchases: [{id, kind, plan_code, specialist_id, amount_tjs, responses, period_days, status: pending|paid|rejected, reject_reason, created_at}]}}`, последние 50 заявок.
- `POST /purchases` — `{kind: chat|responses|company, plan_code?, specialist_id?, comment?}` → 201. `chat` требует `specialist_id`, `responses` — `plan_code`, `company` — `comment`. Повтор неразобранной заявки возвращает прежнюю. 503 — реквизиты не заданы (кроме `company`). Цену и срок для `company` назначает админ. Если мастер к моменту подтверждения `chat` заблокирован, удалён или не одобрен, подтвердить оплату нельзя (422): админ отклоняет заявку и возвращает деньги.

## Chat

- `POST /chats` — `{specialist_id}` → `{data: {id, order_id}}`, чат с мастером из анкеты. 402, пока чат не оплачен (`POST /purchases`, `kind=chat`). Если мастер уже откликался на заказ клиента, чат бесплатный. У чата из анкеты `order_id` и `order` равны null.
- `GET /chats` → `[{id, order: {id,title}, interlocutor: {id,name,avatar_url}, last_message: {body,has_attachment,created_at,sender_id}?, unread_count}]`. Пагинация (20 на страницу). Необязательные фильтры `specialist_id`, `order_id` (UUID; не-UUID → 422): сужают список внутри participant-scope — тред по мастеру/заказу находится одним запросом без обхода страниц; чужой тред фильтром не открывается (пустой список).
- `GET /chats/{id}/messages` → пагинация 20 на страницу `[{id, sender_id, body, attachment_url?, read_at, created_at}]`; чтение помечает входящие read. Не-участнику — 404 (объект не существует для него), а не 403. `attachment_url` — только при фото-вложении (публичный URL диска `public_media`); сам ключ `attachment_s3_key` в ответ не входит. В `GET /chats` у фото без подписи `last_message.body` — «Фото».
- `POST /chats/{id}/messages` — текст `{body ≤2000}` или multipart с фото: необязательное поле `attachment` (файл `image`, `jpg/jpeg/png/webp`, ≤5 МБ) и необязательная подпись `body ≤2000`. Без вложения текст обязателен; с вложением допустим пустой (в БД пишется пустая строка). Фото кладётся на `public_media` в `chat/{chat_id}/`, при сбое создания файл удаляется. Push собеседнику: текст или слово «Фото» при пустой подписи. → message (201). Доступ: только участники (client заказа и specialist отклика); не-участнику — 404 до валидации, файл при этом не сохраняется.
- Контакты: телефон клиента доступен специалисту в `GET /orders/{id}` после `contacts_exchanged` (choose или явное открытие контакта клиентом `POST /orders/{id}/open-contact {bid_id}`, бесплатно).

## Reviews / Reports

- Скрытый админом отзыв не отдаётся и не входит в рейтинг.
- `POST /orders/{id}/reviews` (client, заказ completed без отзыва, один раз; новые заказы завершаются сразу с отзывом) — `{rating: 1..5, comment?}` → ReviewResource; пересчёт rating_avg/reviews_count мастера (job). Не-UUID в `{id}` → 404 (единая семантика с Orders/Chat/Specialist path-идентификаторами).
- `GET /specialists/{userId}/reviews` public → пагинация `[{id, rating, comment, client_name, created_at}]`. Не-UUID в `{userId}` → 404.
- `POST /reports` public — `{reportable_type: "user"|"order"|"review", reportable_id, reason: spam|fraud|abuse|other, comment?}` → 201. UGC-модерация в админке. Rate limit: 10/сутки на IP, 10/сутки на пользователя (если вошёл), 15/сутки на один объект жалобы. На публичных маршрутах вошедший по Bearer опознаётся до throttle (`ResolveSanctumUser` первым в группе `api`): `reporter_id` пишется, per-user бакет и запрет жалобы на себя работают; битый/просроченный токен трактуется как гость. Гость: `reporter_id=null` (требование ревью сторов, AGENTS.md п.8). Валидный UUID без существующего объекта → 404 (`{"message": "Объект жалобы не найден."}`); невалидный формат UUID → 422; жалоба на себя → 422. Гость получает тот же 404 — по коду ответа нельзя отличить «жалоба принята» от «объекта нет».

## Идемпотентность (Idempotency-Key)

Заголовок `Idempotency-Key` — необязательный, 8–80 символов `[A-Za-z0-9._:-]`. Ключ уникален **в паре (пользователь, операция)**: один и тот же ключ на разных операциях — не конфликт.

| Операция | Эндпоинт | Отпечаток (что считается тем же запросом) |
|---|---|---|
| `orders.create` | `POST /orders` | category_id, city_id, district_id, title, description, budget_tjs, address_text, latitude, longitude, desired_date, urgency (фото — нет) |
| `orders.bid` | `POST /orders/{id}/bids` | order_id, message, proposed_price_tjs |
| `orders.open-contact` | `POST /orders/{id}/open-contact` | order_id, bid_id |

Правила общие: тот же ключ + тот же отпечаток → сохранённый ответ без повторной мутации, заголовок ответа `Idempotent-Replay: true`; тот же ключ + другой отпечаток → **422** (`errors.Idempotency-Key`); без заголовка поведение прежнее (мутация выполняется всегда). Ключ хранится вместе с ответом в той же транзакции, что и мутация: откат мутации стирает и ключ. Провалившийся запрос (сеть, 5xx) ключа не оставляет — повтор уходит с тем же ключом.

Записи идемпотентности хранятся `IDEMPOTENCY_RETENTION_DAYS` (по умолчанию 30) дней — столько живёт окно, в котором повтор с тем же ключом возвращает сохранённый ответ. После этого запись удаляется ежедневной командой `orders:prune-idempotency-records`; клиенту это не мешает: на каждое действие он генерирует свежий ключ, а повтор после обрыва связи случается в первые минуты. Удаление аккаунта стирает его записи сразу, вместе с сохранёнными у клиентов ответами с телефоном удалённого мастера.

При удалении аккаунта его записи стираются сразу: в сохранённых ответах телефон, адрес и координаты. Вместе с ними стираются ответы `open-contact`, где был телефон удалённого мастера.

## Лимиты

Общий предохранитель: 60 запросов/мин на пользователя (или на IP для гостя) — группа `api`. Точечные лимиты поверх него:

| Эндпоинт | Лимит | Ключ |
|---|---|---|
| `POST /auth/send-otp` | 5/мин + 100/сут | IP |
| `POST /auth/verify-otp` | 30/мин; 5 попыток на номер | IP / номер |
| `POST /leads` | 5/сут + 3/сут | IP / телефон |
| `POST /requests` | 5/сут + 100/сут | телефон / IP |
| `POST /orders` | 10/мин | пользователь |
| `POST /chats/{id}/messages` | 20/мин | пользователь |
| `POST /purchases` | 10/мин | пользователь |
| `POST /reports` | 10/сут + 10/сут + 15/сут | IP / пользователь / объект |
| `PATCH /auth/*` | 20/мин | пользователь |
| `POST /specialist/portfolio` | 10/мин | пользователь |

Загрузка файлов ограничена отдельно от общего лимита API: портфолио — до 10 фото по 5 МБ за запрос. Без своих потолков общий лимит (60/мин) допускал бы десятки мегабайт в хранилище на аккаунт. При превышении — 429 (`Retry-After`), файлы не сохраняются.

Пределы настраиваются переменными `API_RATE_LIMIT`, `SITE_RATE_LIMIT`, `OTP_SEND_RATE_LIMIT`, `OTP_IP_DAILY_LIMIT`, `OTP_DAILY_LIMIT`, `OTP_GLOBAL_DAILY_LIMIT`, `ORDERS_RATE_LIMIT`, `CHAT_MESSAGES_RATE_LIMIT`, `AUTH_UPDATE_RATE_LIMIT`, `PORTFOLIO_UPLOAD_RATE_LIMIT`, `HEALTH_RATE_LIMIT` (`/health`, по умолчанию 60/мин на IP) (в `config/profi.php` → `rate_limits`).

IP гостя сайта: серверы `web_landing` и `admin-panel` шлют `X-Profi-Site-Key` (общий секрет `SITE_API_KEY`) и `X-Profi-Client-Ip`. При верном ключе лимиты считаются по этому IP; ключ без IP — запрос самого сервера сайта, у него общий лимит `SITE_RATE_LIMIT` (600/мин). Без ключа или с неверным ключом оба заголовка не действуют.

Важно про IP: `bootstrap/app.php` доверяет только непосредственному подключению, а `$request->ip()` берёт **последний** недоверенный элемент цепочки `X-Forwarded-For`. Клиентский `X-Forwarded-For` нельзя пересылать в API: прокси лендинга такого заголовка не форвардит, а критичные лимиты продублированы по номеру/телефону. Поведение зафиксировано тестом `php_backend/tests/Feature/Core/ClientIpResolutionTest.php`.

## Наблюдаемость и служебные эндпоинты

- `GET /health` public — проверка зависимостей сервиса. Эндпоинт **вне базового префикса** `/api/v1` (то есть `{API}/health`) и вне группы `api`: без сессии и без глобального лимита, чтобы мониторинг не съедал квоту API; свой лимит — `HEALTH_RATE_LIMIT` запросов в минуту на IP (429). Ответ: `200 {data: {status: "ok"|"degraded", checks: {database: "ok"|"fail", cache: ..., storage: ..., queue: ..., worker: ..., scheduler: ...}}}`; `503` и `status: "degraded"`, если упали критичные зависимости (`database`, `cache`) — остальные проверки всё равно выполняются; сбой только `storage`, `worker` или `scheduler` — `200` и `status: "degraded"` (проверка хранилища с таймаутом в несколько секунд). `worker` и `scheduler` — `fail`, если процесс не отмечался больше 5 минут; `queue` проверяет только связь с Redis. Наружу отдаются только имена проверок и `ok`/`fail`: ни версий, ни путей, ни DSN, ни текстов исключений (детали — в логах). Laravel-овский `/up` (liveness: «процесс отвечает») остаётся платформенным healthcheck'ом Railway — `/health` для дашбордов и мониторинга: 503 перезапускать контейнер, который просто деградировал, не должен.
- Заголовок `X-Request-Id` — идентификатор запроса. Клиент может прислать свой (8–64 символа `[A-Za-z0-9._:-]`): валидный возвращается в ответе как есть, невалидный заменяется на UUID v7. Ответ **всегда** содержит `X-Request-Id`; тот же id попадает в контекст логов запроса. Мобильный клиент показывает его пользователю в тексте 5xx-ошибки («Код запроса: …»), чтобы он мог назвать его в поддержке.
- В ответе 5xx к `{"message", "errors"}` добавляется **аддитивное** поле `request_id` (тот же id, что в заголовке): пользователь называет его в поддержке, по нему запрос находится в логах. Для 4xx поле не добавляется.
- Ответы API снабжены защитными заголовками: `X-Content-Type-Options: nosniff`, `Referrer-Policy: no-referrer`, `X-Frame-Options: DENY`, `Permissions-Policy: camera=(), microphone=(), geolocation=()`; `Strict-Transport-Security` добавляется только для secure-запросов.

## Пагинация

Laravel standard: `{data: [...], links: {first,last,prev,next}, meta: {current_page, last_page, per_page: 20, total}}`.

## Уведомления (лента)

События копятся в базе и доступны, даже если push выключены. Только свои записи, `auth:sanctum`.

- `GET /notifications` — пагинация по 20, свежие сверху; `?unread=1` — только непрочитанные. Элемент: `{id, type, title, body, data: {order_id?, bid_id?, purchase_id?, kind?, verification_id?, status?}, read_at, created_at}`. Текст готовый, на языке получателя (`users.locale`). Чтение списка ничего не отмечает.
- `GET /notifications/unread-count` → `{data: {unread: N}}`.
- `POST /notifications/read` — `{ids?: [uuid] 1–100}`; без `ids` отмечаются все → `{data: {read: N}}`. Чужие id молча пропускаются, пустой список — 422.

`type`: `bid_received`, `bid_accepted`, `bid_rejected`, `contacts_exchanged`, `order_completed`, `order_cancelled`, `order_expired`, `purchase_paid`, `purchase_rejected`, `specialist_approved`, `specialist_declined`, `verification_approved`, `verification_rejected`, `verification_revoked`. Новый заказ (`order_published`) и сообщение чата (`chat_message`) в ленту не пишутся: для них есть лента заказов и `unread_count` чата. Неизвестный `type` клиент показывает как обычный текст.

Записи хранятся `NOTIFICATION_RETENTION_DAYS` дней (по умолчанию 90). Удаление аккаунта стирает его ленту и чужие записи, где он назван по имени.

## Push (FCM)

События: новый заказ по матчингу (`order_published`), новый отклик клиенту, отклик принят (`bid_accepted`), отклик отклонён при выборе другого мастера (`bid_rejected`), контакты открыты, KYC approved/rejected/revoked, сообщение в чате (`chat_message`), брошенный заказ закрыт (`order_expired`), решения по оплате и анкете мастера (`purchase_paid`, `purchase_rejected`, `specialist_approved`, `specialist_declined`). Два пути доставки: события модуля Orders идут через очередь (`SendPushJob` → `PushNotifierInterface`, лог-драйвер в local/testing, FCM в проде); бейдж «Проверено» (`SpecialistSocialsService`), оплата (`PurchaseService`), одобрение анкеты (`SpecialistApprovalService`) и чат шлют через `DeliverPushJob`, best-effort — сбой push не ломает основную операцию. Временный сбой FCM (нет связи, 429, 5xx) — исключение, поэтому `SendPushJob` повторяет отправку; ответ `UNREGISTERED` стирает мёртвый `fcm_token`.

**Дубли при ретрае.** `MatchSpecialistsJob` (tries=3) при повторном запуске не должен слать второе уведомление о том же заказе тому же мастеру. Для этого ведётся учёт доставок в таблице `push_deliveries`: `dedupe_key` (уникальный; для `order_published` — `order:{order_id}:order_published:{user_id}`, ключ на пару «заказ + мастер»), `user_id`, `type`, `status` (`pending` → `sent`), `attempts`, `sent_at`. Джоба перед отправкой «захватывает» доставку: если по ключу уже есть запись в статусе `sent` — отправка пропускается (дубль не отправляется); если запись `pending` — это ретрай после неудачной отправки, отправка повторяется. Неудачная отправка оставляет запись в `pending`, чтобы ретрай джобы мог её повторить. Записи старше `PUSH_DELIVERY_RETENTION_DAYS` (по умолчанию 30) чистит artisan-команда `push-deliveries:prune` (расписание — ежедневно). Учёт доставок включён только для push с явным `dedupe_key`; остальные события (`bid_received`, `bid_accepted`, `bid_rejected`, `contacts_exchanged`, KYC, чат) шлются как раньше — без изменений.

## Admin JSON (панель `admin-panel`, не Filament)

Отдельный JSON для Next-панели. Filament по `/admin` остаётся. Токен Sanctum в браузер не отдаётся: Next кладёт его в httpOnly-cookie `profi_admin_token` и ходит на Laravel сам. Пользователя эти маршруты не создают.

- `POST /admin/login` public — `{login, password}` → 200 `{data: {token, name, phone, role: "admin"|"moderator"}}`; `phone` может быть `null`. Неверный логин или пароль, чужая роль, неактивный статус — 422 с одним и тем же сообщением; после 5 неудач за 15 минут на пару логин+IP — 429 с `Retry-After`. Учётку создаёт только `php artisan profi:admin-login`. Этим входом пользуется `admin-panel`.
- `POST /admin/otp` public — `{phone}` → 202 `{data: {expires_in, retry_after}}`. Те же лимиты, что у `/auth/send-otp`.
- `POST /admin/verify` public — `{phone, code}` → 200 `{data: {token, name, phone, role: "admin"|"moderator"}}` только если пользователь уже есть, роль `admin` или `moderator`, статус `active`. Иначе 403, учётка не создаётся.
- `GET /admin/me`, `POST /admin/logout` → 204, `GET /admin/desk` — `auth:sanctum`, роль панели и ability токена `panel`. Токен приложения (`api`) на этих маршрутах — 403. Модератор видит заказы и жалобы без телефонов; пользователи, KYC, лиды, заявки клиентов (`requests`) и оплаты для него пустые. Коллекции деска обрезаны 50 строками (категории — 100), свежие сверху; у жалоб и лидов первыми идут ждущие решения; `verifications` — мастера с Instagram или Telegram, а также с бейджем, полученным раньше по паспорту; полное число строк каждой коллекции отдаётся аддитивным `data.totals` (для модератора у скрытых коллекций 0) — панель по нему показывает плашку «Показаны N из M» и честно помечает пустые состояния внутри показанных строк. `stats.ordersToday` — все заказы, созданные сегодня. «Сегодня» и даты строк считаются по `ADMIN_TIMEZONE` (по умолчанию `Asia/Dushanbe`), БД остаётся в UTC.
- `GET /admin/users` (только admin) и `GET /admin/orders` (admin и moderator) — поиск по всей базе: `q` (до 100 символов; полный id пользователя, заказа или мастера находит ровно эту запись) и `page`, 50 строк на страницу → `{data: [строка деска], meta: {current_page, last_page, per_page, total}}`. Пользователи ищутся по имени, телефону и городу; заказы — по заголовку, имени клиента, категории и городу, а у admin ещё и по телефону клиента. Модератору поиск по телефону не работает.
- `GET /admin/reports` (admin и moderator), `GET /admin/verifications`, `GET /admin/leads`, `GET /admin/requests`, `GET /admin/purchases` (только admin), `GET /admin/masters` (admin и moderator, телефон видит только admin) — то же самое для остальных разделов: те же `q`, `page` и формат ответа, порядок как в деске (ждущие решения первыми). Ищут: жалобы — по комментарию и объекту; проверки и оплаты — по имени и телефону, проверки ещё по Instagram и Telegram, оплаты ещё по комментарию; мастера — по имени, у admin ещё по телефону; лиды и заявки — по имени или описанию, телефону, городу и категории.
- Строка `verifications` (и в деске, и в поиске): `{id: userId, userName, phone, instagram, telegram, status: "approved"|"rejected", submittedOn, reason}`, новые сверху. У мастера с бейджем по паспорту `instagram` и `telegram` равны `null`, `submittedOn` — пустая строка; такие строки идут последними. После отзыва строка из списка пропадает, вернуть бейдж можно, только когда мастер укажет Instagram или Telegram. `POST /admin/verifications/{userId}/reject` с `reason` (до 500 символов) отзывает бейдж, `approve` возвращает; оба пишут журнал (`kyc.revoke`, `kyc.approve`, `target_id` — id мастера) и уведомляют мастера. 422 — отзывать или возвращать нечего.
- `GET /admin/actions` — журнал действий администраторов (`auth:sanctum`, роль панели, **только admin**: модератору 403). Фильтры: `action`, `actor_id`, `target_type`, `from`, `to` (ISO-даты по `ADMIN_TIMEZONE`; дата без времени в `to` включает весь день), `page` (20 на страницу) → `{data: [{id, actor_id, actor_name, action, target_type, target_id, meta, created_at}], links, meta}`. `action`: `user.block`, `user.unblock`, `category.create`, `category.update`, `category.delete`, `category.toggle`, `order.cancel`, `kyc.approve`, `kyc.reject`, `kyc.revoke`, `report.resolve`, `report.dismiss`, `lead.contacted`, `request.contacted`, `master.approve`, `master.decline`, `purchase.paid`, `purchase.reject`, `review.hide`; `target_type`: `user`, `category`, `order`, `verification`, `report`, `lead`, `request`, `purchase`, `review`. Журнал append-only: строка пишется при каждом действии админа — и в JSON-деске, и в Filament; `meta` — детали (`from`/`to`, `status`, `reason`, `active`; у `category.update` — изменённые поля, «было → стало»). Запись переживает удаление аккаунта админа: `actor_id` становится null, `actor_name` сохраняется.
- Запись только у `admin`: `POST /admin/users/{userId}/block`, `POST /admin/users/{userId}/unblock`, `PATCH /admin/categories/{categoryId}`, `POST /admin/orders/{orderId}/cancel`, `POST /admin/verifications/{userId}/approve`, `POST /admin/verifications/{userId}/reject`, `POST /admin/reports/{reportId}/resolve`, `POST /admin/reports/{reportId}/dismiss`, `POST /admin/reports/{reportId}/hide-review`, `POST /admin/purchases/{purchaseId}/paid` (для `company` — `{amount_tjs, period_days}`), `POST /admin/purchases/{purchaseId}/reject` (`{reason}`), `POST /admin/leads/{leadId}/contacted`, `POST /admin/requests/{requestId}/contacted`. Модератор на этих маршрутах получает 403.
- Мастеров одобряют admin и moderator: `POST /admin/masters/{userId}/approve`, `POST /admin/masters/{userId}/decline` (`{reason}`).
- Строка `masters` (и в деске, и в поиске; модератор получает `phone: ""`): `{id: userId, name, phone, avatarUrl: string|null, city, services: [string], prices: [{service: string, from: string|null, unit: string|null}], portfolio: [{id, url}], experienceYears, bio, status: "pending"|"approved"|"declined", reason, createdOn}`. `from` — сомони строкой (`"50.00"`), `unit` — как `price_unit` услуги; в `portfolio` до 10 фото, ссылки те же, что в публичной анкете.
- Строка `reports` (и в деске, и в поиске): `{id, target, targetType: "user"|"order"|"review", targetId: uuid|null, targetUserId: uuid|null, canHideReview, reason, status, comment, createdOn}`. `targetId` — id объекта жалобы, он остаётся и после удаления объекта. `targetUserId` — о ком жалоба: сам пользователь, клиент заказа или автор отзыва; `null`, если объект удалён или автора нет.

### Матрица паритета двух админок (Filament `/admin` ↔ Next desk)

Обе поверхности — один и тот же Laravel и одна роль `users.role` (`admin`|`moderator`); расхождение прав между ними — баг, а не фича.

| Операция | Filament | Next desk | Кто может |
|---|---|---|---|
| Вход | OTP-форма Filament (`Login`) | `POST /admin/login` (логин и пароль), токен `panel` в httpOnly-cookie | только существующий active `admin`/`moderator` |
| Пользователи: просмотр | список+карточка | список в `GET /admin/desk`, поиск по всем в `GET /admin/users` | admin; moderator — пусто |
| Пользователи: block/unblock | действия в таблице; операторов админки и себя блокировать нельзя | отдельные действия, тот же запрет | admin |
| Категории | полный CRUD; удалить нельзя, если есть подкатегории или заказы | только вкл/выкл активности (`toggleCategory`) | admin |
| Заказы: просмотр | список+карточка с откликами; телефон клиента/адрес — только admin (колонки скрыты от moderator) | список без телефонов, поиск по всем в `GET /admin/orders` | moderator — чтение без ПДн телефонов |
| Заказы: отмена | действие cancel (visible+guard admin) | `POST /admin/orders/{id}/cancel` | admin |
| «Проверено»: Instagram и Telegram мастера | в карточке пользователя | список, поиск в `GET /admin/verifications` | admin |
| «Проверено»: отозвать и вернуть | — | да, отзыв с причиной | admin |
| Жалобы: просмотр | очередь | список, поиск в `GET /admin/reports` | moderator — чтение |
| Жалобы: resolve/dismiss | да (visible+guard admin, повторное решение запрещено) | да | admin |
| Лиды мастеров | список+«связались» | список+«связались» | admin |
| Заявки клиентов с сайта | — | список+«связались» | admin |
| Мастера: одобрить, отклонить | — | да | admin и moderator |
| Оплаты: подтвердить, отклонить | — | да | admin; moderator — пусто |
| Скрыть отзыв по жалобе | — | да | admin |
| Журнал действий админа | — | `GET /admin/actions` + раздел «Журнал действий» | admin |

Известные осознанные асимметрии: CRUD категорий, правка имени и города пользователя — только Filament; отзыв и возврат бейджа «Проверено», заявки клиентов и журнал действий — только Next desk. Токен приложения (`ability: api`) ни одну поверхность не открывает.

## Demo-режим (web/flutter, пока бэкенд не поднят)

Клиенты принимают `baseUrl` из env (`NEXT_PUBLIC_API_URL` / `--dart-define=API_URL=`). Если не задан — работают на demo-данных, идентичных сидеру каталога (6 городов, 5 категорий с подкатегориями). Demo-данные помечаются в UI как примеры, формы честно сообщают, что сервис не запущен.
