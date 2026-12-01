document.addEventListener('DOMContentLoaded', () => {
    setupAddToCart();
});


function setupAddToCart() {

    const addToCartButton =
        document.getElementById('add-to-cart-btn');

    const quantityInput =
        document.getElementById('cart-quantity');

    const cartMessage =
        document.getElementById('cart-message');


    if (!addToCartButton) {
        return;
    }


    addToCartButton.addEventListener('click', async () => {

        const params =
            new URLSearchParams(window.location.search);

        const productId =
            params.get('id');

        const quantity =
            Number(quantityInput.value);


        // Validate product ID
        if (!productId) {

            showCartMessage(
                'Product ID is missing.',
                'danger'
            );

            return;
        }


        // Validate quantity
        if (
            !Number.isInteger(quantity) ||
            quantity <= 0
        ) {

            showCartMessage(
                'Quantity must be greater than 0.',
                'danger'
            );

            return;
        }


        try {

            addToCartButton.disabled = true;
            addToCartButton.textContent = 'Adding...';


            const response = await fetch('/cart/items', {

                method: 'POST',

                headers: {
                    'Content-Type': 'application/json'
                },

                body: JSON.stringify({
                    productId: Number(productId),
                    quantity: quantity
                })

            });


            const result =
                await response.json();


            if (!response.ok) {

                showCartMessage(
                    result.message || 'Failed to add product to cart.',
                    'danger'
                );

                return;
            }


            showCartMessage(
                'Product added to cart successfully!',
                'success'
            );


            // Reset quantity
            quantityInput.value = 1;


        } catch (error) {

            console.error(
                'Error adding product to cart:',
                error
            );

            showCartMessage(
                'Unable to add product to cart.',
                'danger'
            );

        } finally {

            addToCartButton.disabled = false;
            addToCartButton.textContent = 'Add to Cart';

        }

    });

}


function showCartMessage(message, type) {

    const cartMessage =
        document.getElementById('cart-message');


    cartMessage.textContent = message;

    cartMessage.className =
        `alert alert-${type} mt-3`;

    cartMessage.style.display = 'block';

}