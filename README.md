# Database-First Restaurant Ordering

A restaurant ordering app built around a PostgreSQL schema. Database constraints and stored procedures enforce review rules, a SQL function powers the admin dashboard, and transactional checkout saves the discounted total and clears purchased cart items together. Discount tiers are configured in database tables and evaluated by the Express app.

## Set up locally

Use Node.js 24 or later with npm, and PostgreSQL 18 with its command-line tools (`createdb` and `psql`). Run the commands from the repository root unless you are already in the app directory.

```sh
cd restaurant_ordering_system_student
npm ci
createdb -h localhost -U postgres restaurant_demo
psql -h localhost -U postgres -d restaurant_demo -X -v ON_ERROR_STOP=1 --single-transaction -f database/BrianOskar_Db.sql
psql -h localhost -U postgres -d restaurant_demo -X -v ON_ERROR_STOP=1 -f database/demo_seed.sql
```

Replace `postgres` with your local PostgreSQL role if needed. [BrianOskar_Db.sql](restaurant_ordering_system_student/database/BrianOskar_Db.sql) restores the schema and the database routines used by reviews and the dashboard. [demo_seed.sql](restaurant_ordering_system_student/database/demo_seed.sql) adds sample menu items and discount rules. Run both scripts once against a fresh demo database. The schema dump already creates the application tables, so skip Prisma migrations for this setup.

Copy [`.env.example`](restaurant_ordering_system_student/.env.example) to `restaurant_ordering_system_student/.env` and set your connection details and a unique session secret. URL-encode special characters in the database password. Keep `.env` local.

```dotenv
DATABASE_URL=postgresql://postgres:YOUR_PASSWORD@localhost:5432/restaurant_demo
SESSION_SECRET=replace-with-a-long-random-value
PORT=3000
```

```sh
npx prisma generate
node server.js
```

Open [http://localhost:3000/register](http://localhost:3000/register) and create a member account. Return to [the sign-in page](http://localhost:3000/login) for later sessions. On Windows PowerShell, use `npm.cmd` and `npx.cmd` if execution policy blocks the PowerShell launchers.

## Try checkout, reviews, and the dashboard

1. Open [Products](http://localhost:3000/member/products), add seven Margherita Pizzas to the cart, and open checkout. The $132.30 subtotal gets a $26.46 product discount, a $5.29 cart discount, and free delivery. The preview and the saved order both total **$100.55**.
2. Register a second account to use as your demo admin. Use the SQL below to complete the member's pizza order and grant admin permissions to the second account. Replace the example email addresses with the ones you registered.
3. Sign in as the original member and open [My Orders](http://localhost:3000/member/orders). Expand **Write a review** under the pizza in the completed order and post a rating. You can also review from the pizza's product page. Open [My Reviews](http://localhost:3000/member/reviews) to edit or delete it.
4. Sign in again as the promoted account to open [the admin dashboard](http://localhost:3000/dashboard). Filter by today's date and the **Pizza** category. Clear resets the filters.

Run this SQL in `psql` connected to `restaurant_demo` or in your PostgreSQL query editor:

```sql
-- Find the demo member's order ID and check its saved total.
SELECT o.order_id, o.status, o.total_amount
FROM sale_order AS o
JOIN member AS m USING (member_id)
WHERE m.email = 'member@example.test'
ORDER BY o.order_id DESC;

-- Replace 1 with the order ID from the query above.
UPDATE sale_order AS o
SET status = 'COMPLETED'
FROM member AS m
WHERE o.member_id = m.member_id
  AND m.email = 'member@example.test'
  AND o.order_id = 1
  AND o.status = 'PACKING';

-- Promote a separate, newly registered demo account.
UPDATE member_role AS r
SET role = 'ADMIN'
FROM member AS m
WHERE r.member_id = m.member_id
  AND m.email = 'admin@example.test'
  AND r.role = 'USER';
```

Checkout creates the order, saves its line items, and clears the purchased cart items in one transaction. Product and cart discounts stack before the app selects the delivery fee. Add rows to `discount_rule` to extend the existing product quantity, cart value, or delivery tiers. Reviews are limited to one per order item from a member's own completed orders.

## Prisma ORM and migrations

The app uses Prisma ORM for PostgreSQL access, including transactional checkout. The data model lives in [prisma/schema.prisma](restaurant_ordering_system_student/prisma/schema.prisma). Review procedures and the dashboard summary function are called through Prisma raw queries.

- `npx prisma generate` builds the client used by the app. Run it after installing dependencies or changing the Prisma schema.
- [prisma/migrations/](restaurant_ordering_system_student/prisma/migrations/) contains the tracked schema migration history, including the PostgreSQL baseline and the cart and discount tables.
- For the demo setup above, restore the SQL dump first. It creates the schema and PostgreSQL routines together. Skip running migrations against that restored database because the tables already exist. The migration history alone does not install the review and dashboard routines used by the app.

## Project structure

Paths in this table are relative to `restaurant_ordering_system_student/`.

| Path | Purpose |
| --- | --- |
| `server.js` | Express entry point, sessions, and route mounting |
| `routes/`, `controllers/`, `middleware/` | Page and API routes, request handlers, and role checks |
| `models/`, `config/prisma.js` | Database access, review procedures, discount calculations, and transactional checkout |
| `views/`, `public/` | Bootstrap HTML, browser scripts, and styles |
| `prisma/` | Prisma data model and migration history |
| `database/` | Schema dump, demo seed, and SQL routine references |

`npm test` is a placeholder. Use the walkthrough above to smoke-test checkout, reviews, and filtering.
