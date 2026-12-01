-- CreateTable
CREATE TABLE "discount" (
    "discount_id" SERIAL NOT NULL,
    "name" VARCHAR(100) NOT NULL,
    "description" TEXT,
    "discount_type" VARCHAR(30) NOT NULL,
    "discount_value" DECIMAL(10,2),
    "is_stackable" BOOLEAN NOT NULL DEFAULT true,
    "is_active" BOOLEAN NOT NULL DEFAULT true,
    "start_date" TIMESTAMP(6),
    "end_date" TIMESTAMP(6),

    CONSTRAINT "discount_pkey" PRIMARY KEY ("discount_id")
);

-- CreateTable
CREATE TABLE "discount_rule" (
    "rule_id" SERIAL NOT NULL,
    "discount_id" INTEGER NOT NULL,
    "minimum_quantity" INTEGER,
    "minimum_cart_value" DECIMAL(10,2),
    "discount_percentage" DECIMAL(5,2),
    "discount_amount" DECIMAL(10,2),
    "delivery_fee" DECIMAL(10,2),

    CONSTRAINT "discount_rule_pkey" PRIMARY KEY ("rule_id")
);

-- CreateTable
CREATE TABLE "discount_product" (
    "discount_id" INTEGER NOT NULL,
    "product_id" INTEGER NOT NULL,

    CONSTRAINT "discount_product_pkey" PRIMARY KEY ("discount_id","product_id")
);

-- AddForeignKey
ALTER TABLE "discount_rule" ADD CONSTRAINT "discount_rule_discount_id_fkey" FOREIGN KEY ("discount_id") REFERENCES "discount"("discount_id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "discount_product" ADD CONSTRAINT "discount_product_discount_id_fkey" FOREIGN KEY ("discount_id") REFERENCES "discount"("discount_id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "discount_product" ADD CONSTRAINT "discount_product_product_id_fkey" FOREIGN KEY ("product_id") REFERENCES "product"("product_id") ON DELETE CASCADE ON UPDATE CASCADE;
