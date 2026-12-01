import { prisma, Prisma } from "../config/prisma.js";
import { getDiscountSummary } from "./discountModel.js";

export async function placeOrder(memberId, expectedTotal) {
    for (let attempt = 1; ; attempt++) {
        try {
            return await prisma.$transaction(async tx => {
                const summary = await getDiscountSummary(memberId, tx);
                if (!summary.items.length) {
                    return { conflict: "Your cart has no available items to order." };
                }
                if (expectedTotal !== undefined && expectedTotal !== summary.finalTotal) {
                    return { conflict: "Your total changed. Review the updated total before placing your order." };
                }

                const order = await tx.sale_order.create({
                    data: {
                        member_id: memberId,
                        total_amount: summary.finalTotal,
                        status: "PACKING",
                        sale_order_item: {
                            create: summary.items.map(item => ({
                                product_id: item.product_id,
                                quantity: item.quantity,
                                unit_price: item.unit_price,
                                subtotal: item.unit_price.times(item.quantity)
                            }))
                        }
                    },
                    select: { order_id: true, total_amount: true }
                });

                await tx.cart_item.deleteMany({
                    where: {
                        cart_id: summary.cart_id,
                        cart_item_id: { in: summary.items.map(item => item.cart_item_id) }
                    }
                });
                return order;
            }, { isolationLevel: Prisma.TransactionIsolationLevel.Serializable });
        } catch (error) {
            if (error.message === "Cart not found") {
                return { conflict: "Your cart has no available items to order." };
            }
            if (error.code !== "P2034" || attempt === 3) throw error;
        }
    }
}
