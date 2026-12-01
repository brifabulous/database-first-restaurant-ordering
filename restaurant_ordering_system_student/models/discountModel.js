import { prisma, Prisma } from "../config/prisma.js";

// Round monetary values to 2 decimal places
function roundMoney(value) {
    return new Prisma.Decimal(value).toDecimalPlaces(2).toNumber();
}

function percentageOf(amount, percentage) {
    return roundMoney(new Prisma.Decimal(amount).times(percentage).div(100));
}

// ========================================
// Get Active Discounts
// ========================================

export async function getActiveDiscounts(db = prisma) {
    try {
        const now = new Date();
        return await db.discount.findMany({
            where: {
                is_active: true,
                AND: [
                    { OR: [{ start_date: null }, { start_date: { lte: now } }] },
                    { OR: [{ end_date: null }, { end_date: { gte: now } }] }
                ]
            },
            include: {
                discount_rules: true,
                discount_products: {
                    include: {
                        product: true
                    }
                }
            },
            orderBy: {
                discount_id: "asc"
            }
        });
    } catch (error) {

        if (error instanceof Prisma.PrismaClientKnownRequestError) {
            throw new Error("Failed to retrieve discounts");
        }

        throw error;
    }
}

// ========================================
// Get Member Cart
// ========================================

export async function getCartForDiscount(memberId, db = prisma) {
    try {

        const cart = await db.cart.findUnique({
            where: {
                member_id: memberId
            },
            include: {
                cart_item: {
                    include: {
                        product: true
                    },
                    orderBy: {
                        cart_item_id: "asc"
                    }
                }
            }
        });

        if (!cart) {
            throw new Error("Cart not found");
        }

        return cart;

    } catch (error) {

        if (error instanceof Prisma.PrismaClientKnownRequestError) {
            throw new Error("Failed to retrieve cart");
        }

        throw error;
    }
}

// ========================================
// Calculate Product Discounts
// ========================================

export function calculateProductDiscounts(cartItems, discounts) {

    const productDiscounts = [];
    let totalProductDiscount = 0;

    for (const item of cartItems) {

        const applicableDiscounts = discounts.filter(discount => {

            // Only product quantity discounts
            if (discount.discount_type !== "PRODUCT_QUANTITY") {
                return false;
            }

            // Check whether this discount applies to this product
            return discount.discount_products.some(
                dp => dp.product_id === item.product_id
            );
        });

        for (const discount of applicableDiscounts) {

            // Find all quantity rules
            const applicableRules = discount.discount_rules.filter(rule =>

                rule.minimum_quantity !== null &&
                item.quantity >= rule.minimum_quantity &&
                rule.discount_percentage !== null
            );

            if (applicableRules.length === 0) {
                continue;
            }

            // Select the highest applicable tier
            const bestRule = applicableRules.reduce(
                (best, current) => {

                    if (!best) {
                        return current;
                    }

                    return current.minimum_quantity > best.minimum_quantity
                        ? current
                        : best;
                },
                null
            );

            const subtotal = roundMoney(
                Number(item.unit_price) * item.quantity
            );

            const discountAmount = percentageOf(subtotal, bestRule.discount_percentage);

            totalProductDiscount = roundMoney(
                totalProductDiscount + discountAmount
            );

            productDiscounts.push({
                discount_id: discount.discount_id,
                discount_name: discount.name,
                product_id: item.product_id,
                product_name: item.product.name,
                quantity: item.quantity,
                discount_percentage:
                    Number(bestRule.discount_percentage),
                discount_amount: discountAmount
            });

            // If this discount is not stackable,
            // don't continue applying another discount
            // to this product.
            if (!discount.is_stackable) {
                break;
            }
        }
    }

    return {
        discounts: productDiscounts,
        totalDiscount: roundMoney(totalProductDiscount)
    };
}

// ========================================
// Calculate Cart Value Discounts
// ========================================

export function calculateCartValueDiscount(
    cartTotal,
    discounts
) {

    const applicableDiscounts = discounts.filter(
        discount =>
            discount.discount_type === "CART_VALUE"
    );

    let bestDiscount = null;

    for (const discount of applicableDiscounts) {

        const applicableRules =
            discount.discount_rules.filter(rule =>
                rule.minimum_cart_value !== null &&
                cartTotal >= Number(rule.minimum_cart_value) &&
                rule.discount_percentage !== null
            );

        if (applicableRules.length === 0) {
            continue;
        }

        const bestRule = applicableRules.reduce(
            (best, current) => {

                if (!best) {
                    return current;
                }

                return Number(current.minimum_cart_value) >
                    Number(best.minimum_cart_value)
                    ? current
                    : best;
            },
            null
        );

        const discountAmount = percentageOf(cartTotal, bestRule.discount_percentage);

        if (
            !bestDiscount ||
            discountAmount > bestDiscount.discount_amount
        ) {
            bestDiscount = {
                discount_id: discount.discount_id,
                discount_name: discount.name,
                discount_percentage:
                    Number(bestRule.discount_percentage),
                discount_amount: discountAmount
            };
        }
    }

    return bestDiscount;
}

// ========================================
// Calculate Delivery Discount
// ========================================

export function calculateDeliveryDiscount(
    cartTotal,
    discounts
) {

    const deliveryDiscount = discounts.find(
        discount =>
            discount.discount_type === "DELIVERY"
    );

    if (!deliveryDiscount) {
        return {
            deliveryFee: 0,
            discountAmount: 0
        };
    }

    const applicableRules =
        deliveryDiscount.discount_rules.filter(rule =>
            rule.minimum_cart_value !== null &&
            cartTotal >= Number(rule.minimum_cart_value) &&
            rule.delivery_fee !== null
        );

    if (applicableRules.length === 0) {
        return {
            deliveryFee: 0,
            discountAmount: 0
        };
    }

    // Highest applicable cart value tier
    const bestRule = applicableRules.reduce(
        (best, current) => {

            if (!best) {
                return current;
            }

            return Number(current.minimum_cart_value) >
                Number(best.minimum_cart_value)
                ? current
                : best;
        },
        null
    );

    return {
        deliveryFee: roundMoney(bestRule.delivery_fee),
        discountAmount:
            Number(bestRule.delivery_fee) === 0
                ? 0
                : null
    };
}

// ========================================
// Get Complete Discount Summary
// ========================================

export async function getDiscountSummary(memberId, db = prisma) {

    // Get cart
    const cart = await getCartForDiscount(memberId, db);

    // Get active discounts
    const discounts = await getActiveDiscounts(db);

    const cartItems = cart.cart_item.filter(item => item.product.is_available !== false);

    // Calculate original cart subtotal
    const subtotal = roundMoney(
        cartItems.reduce(
            (total, item) =>
                total +
                Number(item.unit_price) * item.quantity,
            0
        )
    );

    // Product discounts
    const productDiscountResult =
        calculateProductDiscounts(
            cartItems,
            discounts
        );

    // Amount after product discounts
    const subtotalAfterProductDiscount = roundMoney(
        subtotal -
        productDiscountResult.totalDiscount
    );

    // Cart-value discount
    const cartValueDiscount =
        calculateCartValueDiscount(
            subtotalAfterProductDiscount,
            discounts
        );

    const cartValueDiscountAmount =
        cartValueDiscount
            ? cartValueDiscount.discount_amount
            : 0;

    // Amount after all product/cart discounts
    const discountedSubtotal = roundMoney(
        subtotalAfterProductDiscount -
        cartValueDiscountAmount
    );

    // Delivery
    const delivery = cartItems.length
        ? calculateDeliveryDiscount(
            discountedSubtotal,
            discounts
        )
        : { deliveryFee: 0 };

    // Final amount
    const finalTotal = roundMoney(
        discountedSubtotal +
        delivery.deliveryFee
    );

    return {
        cart_id: cart.cart_id,

        items: cartItems,

        unavailableItemCount: cart.cart_item.length - cartItems.length,

        subtotal: roundMoney(subtotal),

        productDiscounts:
            productDiscountResult.discounts,

        totalProductDiscount:
            roundMoney(productDiscountResult.totalDiscount),

        cartValueDiscount,

        totalCartValueDiscount:
            roundMoney(cartValueDiscountAmount),

        discountedSubtotal:
            roundMoney(discountedSubtotal),

        deliveryFee:
            roundMoney(delivery.deliveryFee),

        finalTotal:
            roundMoney(finalTotal)
    };
}
