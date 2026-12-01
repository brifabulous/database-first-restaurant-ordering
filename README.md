# Database-First Restaurant Ordering System

A full-stack restaurant ordering application developed for the **Database Systems (DBS)** module at Singapore Polytechnic. The project demonstrates how a PostgreSQL relational database, stored routines, and transaction management can support a practical ordering system with separate member and administrator experiences.

Members browse a menu, manage a cart, receive tiered discounts, place orders, and review items from completed orders. Administrators can view a database-driven order dashboard with filtering and sorting.

## Project overview

| | |
| --- | --- |
| Developer | Brian Oskar |
| Institution | Singapore Polytechnic |
| Module | Database Systems (DBS) |
| Project type | Database-driven full-stack web application |
| Focus | Relational database design, SQL/PL/pgSQL, Prisma ORM, transactional checkout and reporting |

## Key features

- **Authentication and role-based access:** member registration, login, logout and protected member/admin routes using server-side sessions and bcrypt password hashing.
- **Product catalogue:** browse available menu items and product details.
- **Shopping cart:** add, update or remove cart items and retrieve a cart summary.
- **Database-driven discounts:** product quantity tiers, cart-value discounts and delivery fee tiers are stored in PostgreSQL and evaluated by the application.
- **Transactional checkout:** recalculate the final total, create an order and its line items, and clear purchased cart items as one transaction.
- **Member order history:** retrieve the signed-in member's own orders and review eligible items from completed orders.
- **Product reviews:** create, read, edit and delete a member's reviews using PostgreSQL functions and procedures. The database enforces ownership, order eligibility and uniqueness.
- **Admin order dashboard:** filter orders by date and product category, sort the results, and retrieve product and quantity summaries using a PostgreSQL function.

## Tech stack

| Layer | Technologies | Role in the project |
| --- | --- | --- |
| Frontend | HTML5, CSS3, vanilla JavaScript, Bootstrap 5.1.3 | Menu, cart, checkout, reviews and dashboard interfaces |
| Asynchronous communication | AJAX using the native Fetch API | Exchange JSON data with HTTP endpoints without a full-page reload |
| Backend | Node.js, Express.js 4.x, ES modules | HTTP server, routing, controllers, business logic and static assets |
| Database | PostgreSQL 18 (schema exported with 18.4), SQL, PL/pgSQL | Relational storage, constraints, stored procedures, functions, aggregation and transactions |
| ORM and driver | Prisma ORM 7.x, Prisma Client, `@prisma/adapter-pg`, `pg` | Type-aware database access, schema modelling, relations, migrations and raw SQL calls |
| Authentication | `express-session`, `bcryptjs` | Server-side sessions, role checks and password hashing |
| Configuration | `dotenv` | Load connection details, application port and session secret from environment variables |
| Development | npm, tsx, Prisma CLI, psql, createdb, Git, GitHub | Dependency management, execution, database setup and version control |

## Architecture

The application separates presentation, routing, middleware, request handling and data access. Prisma handles normal relational queries while PostgreSQL functions and procedures implement database-side review rules and reporting.

```mermaid
flowchart LR
    A["Browser: HTML, CSS, JS, Bootstrap"] -->|Fetch / JSON| B["Express routes"]
    B --> C["Session and role checks"]
    C --> D["Controllers and models"]
    D --> E["Prisma Client + PostgreSQL adapter"]
    E --> F[("PostgreSQL")]
    F --- G["Constraints, functions and procedures"]
```

## Database design and implementation

| Data group | Tables | Purpose |
| --- | --- | --- |
| Members and roles | `member`, `member_role` | Accounts, hashed passwords and access roles |
| Products | `product` | Menu item details, prices, categories and availability |
| Shopping cart | `cart`, `cart_item` | A member's cart and product quantities |
| Promotions | `discount`, `discount_rule`, `discount_product` | Discount types, qualification tiers and applicable products |
| Orders | `sale_order`, `sale_order_item` | Committed orders, final totals and order line items |
| Reviews | `feedback`, `response` | Product feedback and database-level response records |

The schema uses primary and foreign keys, one-cart-per-member uniqueness, unique cart/product pairs, and a unique member/order-item review constraint. See [the Prisma schema](restaurant_ordering_system_student/prisma/schema.prisma) and [PostgreSQL schema dump](restaurant_ordering_system_student/database/BrianOskar_Db.sql) for the complete data model.

### SQL functions and stored procedures

| Routine | Purpose |
| --- | --- |
| `create_feedback` | Validate rating, order ownership, completed status and product correspondence before inserting a review |
| `get_feedback` | Retrieve feedback using optional review, member, product and order-item filters |
| `update_feedback`, `delete_feedback` | Restrict changes to the member who owns the review |
| `get_sale_order_summary` | Aggregate order data with joins, quantity totals, product lists, date/category filtering and validated sorting |

The live app invokes these routines using parameterised Prisma raw queries. Supporting SQL files document the feedback CRUD, response routines and dashboard summary function. The response routines are included at database level; a separate response-management UI is not part of the documented member workflow.

### Discount calculation and transactional checkout

1. Retrieve the member's cart and active discount rules.
2. Apply applicable product quantity discounts.
3. Calculate the best applicable cart-value discount on the remaining subtotal.
4. Determine the delivery fee from the discounted subtotal.
5. Recalculate the total at checkout and reject a conflicting submitted total.
6. In a **serializable Prisma transaction**, create the order and line items, then remove only the purchased cart items. Retry transaction conflicts up to three attempts.

This keeps the saved order total and cart state consistent if checkout succeeds or fails. The application uses decimal-aware percentage calculations and rounding to two decimal places.

## Getting started — local setup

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
npm start
```

The start script runs `tsx server.js`; alternatively, use `node server.js` with the supported Node.js version. Press **Ctrl+C** to stop the server.

Open [http://localhost:3000/register](http://localhost:3000/register) and create a member account. Return to [the sign-in page](http://localhost:3000/login) for later sessions. On Windows PowerShell, use `npm.cmd` and `npx.cmd` if execution policy blocks the PowerShell launchers.

## Manual demonstration walkthrough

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

The seed-based example demonstrates the expected discount calculation:

| Calculation | Amount |
| --- | ---: |
| 7 Margherita Pizzas × $18.90 | $132.30 |
| Product quantity discount (20%) | −$26.46 |
| Cart-value discount (5% of $105.84) | −$5.29 |
| Delivery fee | $0.00 |
| **Final total** | **$100.55** |

Add rows to `discount_rule` to extend the existing product quantity, cart value or delivery tiers. Reviews are limited to one per order item from a member's own completed orders. The SQL updates above are for preparing the demo database, not a claim that the administrator interface supports changing order statuses.

## Prisma ORM and migrations

The app uses Prisma ORM for PostgreSQL access, including transactional checkout. The data model lives in [prisma/schema.prisma](restaurant_ordering_system_student/prisma/schema.prisma). Review procedures and the dashboard summary function are called through Prisma raw queries.

- `npx prisma generate` builds the client used by the app. Run it after installing dependencies or changing the Prisma schema.
- [prisma/migrations/](restaurant_ordering_system_student/prisma/migrations/) contains the tracked schema migration history, including the PostgreSQL baseline and the cart and discount tables.
- For the demo setup above, restore the SQL dump first. It creates the schema and PostgreSQL routines together. Skip running migrations against that restored database because the tables already exist. The migration history alone does not install the review and dashboard routines used by the app.

## Main HTTP endpoints

| Method | Endpoint | Purpose | Access |
| --- | --- | --- | --- |
| POST | `/register`, `/login` | Register or sign in | Public |
| GET | `/logout`, `/api/auth/status` | End or check a session | Session-related |
| GET | `/products`, `/products/:id` | Browse menu data | Public |
| GET, POST | `/cart/items` | List or add cart items | Member session |
| PUT, DELETE | `/cart/items/:cartItemId` | Update or remove an item | Member session |
| GET | `/cart/summary` | Retrieve cart summary | Member session |
| GET | `/discounts`, `/discounts/summary` | Retrieve active discounts or calculate a checkout preview | Member session |
| POST | `/checkout` | Place an order | Member session |
| GET | `/api/orders/mine` | Retrieve the signed-in member's orders | Member session |
| GET | `/feedback/mine`, `/feedback/product/:productId` | Retrieve own or product reviews | Signed-in |
| GET | `/feedback/product/:productId/eligible-items` | Retrieve review-eligible ordered items | Signed-in |
| POST | `/feedback` | Create a review | Signed-in |
| PATCH, DELETE | `/feedback/:feedbackId` | Update or delete an owned review | Signed-in |
| GET | `/api/dashboard` | Retrieve the filtered order summary | Admin |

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

## Testing and project scope

Use the manual walkthrough above to smoke-test checkout, order history, review rules and dashboard filtering. `npm test` is currently a placeholder rather than an automated test suite. The application is an educational portfolio project intended for local demonstration, not a production restaurant service. No real payment processing is included. Session storage uses the default in-memory Express session store.

## Author

**Brian Oskar** — Diploma in Information Technology, Singapore Polytechnic.

Developed as a Database Systems module project and prepared for portfolio presentation.

