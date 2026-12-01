-- AlterTable
ALTER TABLE "cart_item" ADD COLUMN     "cartCart_id" INTEGER;

-- AddForeignKey
ALTER TABLE "cart" ADD CONSTRAINT "cart_member_id_fkey" FOREIGN KEY ("member_id") REFERENCES "member"("member_id") ON DELETE CASCADE ON UPDATE NO ACTION;

-- AddForeignKey
ALTER TABLE "cart_item" ADD CONSTRAINT "cart_item_cartCart_id_fkey" FOREIGN KEY ("cartCart_id") REFERENCES "cart"("cart_id") ON DELETE SET NULL ON UPDATE CASCADE;
