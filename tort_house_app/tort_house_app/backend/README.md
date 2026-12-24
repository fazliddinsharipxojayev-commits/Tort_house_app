# Tort House API

This Node.js API and PostgreSQL database replace the hosted Supabase backend. The Flutter app uses the `/v1` routes; the admin panel uses `/v1/admin`. The API creates its schema at startup.

## Railway configuration

Deploy this monorepo from its root and set the Railway service to use `railway.json`. Add a Railway PostgreSQL service and set these API service variables:

- `DATABASE_URL`: reference the Railway PostgreSQL connection URL.
- `JWT_SECRET`: a random secret of at least 32 characters.
- `ADMIN_LOGIN` and `ADMIN_PASSWORD`: the initial panel account; password must be at least 12 characters.
- `ADMIN_CANCEL_PIN`: 4–8 digit PIN required for cancelling prepared orders.
- `CLOPOS_ENCRYPTION_KEY`: base64-encoded 32 random bytes, required to store Clopos secrets encrypted.
- `CORS_ORIGINS`: the exact Render admin-panel origin, such as `https://tort-house-admin.onrender.com`.

Generate the two secrets locally with Node.js; set the printed values directly in Railway:

```powershell
node -e "console.log(require('node:crypto').randomBytes(32).toString('base64'))"
node -e "console.log(require('node:crypto').randomBytes(32).toString('hex'))"
```

Use the first value for `CLOPOS_ENCRYPTION_KEY` and the second for `JWT_SECRET`. Choose the admin password and cancellation PIN yourself.

Never commit `.env` files or share these secrets in chat. Set them in Railway's Variables page.

The API's `/health` endpoint checks both the service and PostgreSQL connection. Uploaded images are stored in PostgreSQL so they survive service restarts.

## Local testing

Copy `.env.example` to `.env` and replace every placeholder. Set `DATABASE_URL` to a PostgreSQL database you control, then run:

```powershell
npm install
npm test
npm run start:local
```

The integration tests use an embedded PostgreSQL engine and need no hosted database. The local API itself still needs PostgreSQL.

## Data migration

The new database starts empty. Before switching the app, migrate the existing catalog, settings, branch availability, and other required records to PostgreSQL. Live order history should only be imported if the owner exports it. Clopos credentials are not copied; enter them again in the new admin panel so the API can encrypt them using `CLOPOS_ENCRYPTION_KEY`.

Clopos menu and stock synchronization is triggered from the admin panel and also runs on the API's background schedule while the service is awake. Railway free/testing services may sleep, so scheduled refreshes are not guaranteed during sleep.
