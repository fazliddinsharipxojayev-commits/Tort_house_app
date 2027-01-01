# Tort House API

This Node.js API and PostgreSQL database replace the hosted Supabase backend. The Flutter app uses the `/v1` routes; the admin panel uses `/v1/admin`. The API creates its schema at startup.

## Render deployment

The root `render.yaml` defines three Render resources: the API, admin panel, and private-network PostgreSQL database. Create them together as a Render Blueprint from the repository root. Render connects the API to PostgreSQL and passes the API/admin public URLs between services.

During Blueprint setup, provide `ADMIN_LOGIN`, `ADMIN_PASSWORD` (at least 12 characters), and `ADMIN_CANCEL_PIN` (4–8 digits) when prompted. Render generates `JWT_SECRET` and `CLOPOS_ENCRYPTION_KEY`. Never commit `.env` files or share these secrets in chat.

The API's `/health` endpoint checks both the service and PostgreSQL connection. Uploaded images are stored in PostgreSQL so they survive service restarts.

The included Blueprint uses Render's free plans for testing. Free web services spin down when idle, and free PostgreSQL expires 30 days after creation. Do not use this database for long-term or production data; upgrade it or back up and migrate before expiration.

## Local testing

Copy `.env.example` to `.env` and replace every placeholder. Set `DATABASE_URL` to a PostgreSQL database you control, then run:

```powershell
npm install
npm test
npm run start:local
```

The integration tests use an embedded PostgreSQL engine and need no hosted database. The local API itself still needs PostgreSQL.

## Data migration

The new database starts empty. Create the branches, categories, and settings in the admin panel. Then enter Clopos credentials there, map Clopos categories to app categories, and run a menu/stock sync. Clopos credentials are not copied; the API encrypts them using `CLOPOS_ENCRYPTION_KEY`.

The API polls Clopos stock every two minutes and the menu every 30 minutes while the service is awake. The mobile app refreshes its catalog about once a minute while it is open. “Hozir yangilash” in the admin panel starts a menu and stock sync immediately; pulling to refresh in the mobile app only fetches the latest catalog already stored by the API. This is polling, not an instant push for every Clopos change. If the backend service sleeps or stops, scheduled refreshes pause until it runs again.

The legacy Clopos connection supplies product details and categories. For each linked venue, grant both `menu.products:read` and `inventory.stock:read` in the [Clopos Developer Portal](https://developer.clopos.com) and approve the installation for the brand's venues. Menu sync reads `/v1/menu/products` with the installation and venue headers. Only products marked on sale at that venue are listed. A failed menu read keeps the last saved assortment. Stock refreshes alone never change which products are listed.

In the branch's Clopos connection form, enter the app's Open API Client ID and Secret and that brand's Installation ID. The existing numeric Venue ID is sent as `X-Venue-Id`. App secrets are encrypted at rest; the same app secret can be reused for other branches. The stock sync reads `/v1/inventory/stock`, sums `quantity - reserved` across the venue's storages, and treats missing counted products as zero.

For immediate stock refreshes on Clopos order and receipt events, configure the Developer Portal webhook URL as `https://welcoming-curiosity-production-217d02fc.up.railway.app/api/webhooks/clopos`. Add `CLOPOS_WEBHOOK_SECRET` to the Railway backend service using the signing secret provided by Clopos; do not put it in the admin panel or commit its value. Webhook requests are signature-checked against the raw body and a five-minute timestamp window, then queue a branch stock sync with a four-second cooldown. The existing two-minute stock polling remains enabled as a fallback.
