import express from "express";
import session from "express-session";
import bodyParser from "body-parser";
import dotenv from "dotenv";

// const express = require('express');
// const session = require('express-session');
// const bodyParser = require('body-parser');
// const path = require('path');
// require('dotenv').config();

dotenv.config();
if (!process.env.SESSION_SECRET) {
    throw new Error("Set SESSION_SECRET in the environment before starting the app.");
}
// const authRoutes = require('./routes/auth'); //huh

import authRoutes from "./routes/auth.js";
import dashboardRoutes from "./routes/dashboard.js";
import apiRoutes from "./routes/api.js";
import productsRoutes from "./routes/products.js";
import productsPageRoutes from "./routes/productsPage.js";

import cartRoutes from "./routes/cart.js";

//for checkout.html
import discountPageRoutes from "./routes/discountPage.js";
import discountRoutes from "./routes/discount.js";
import checkoutRoutes from "./routes/checkout.js"


import feedbackRoutes from "./routes/feedback.js";


const app = express();
const PORT = process.env.PORT || 3000;

// Middleware
app.use(bodyParser.urlencoded({ extended: true }));
app.use(bodyParser.json());

// Session configuration
app.use(session({
    secret: process.env.SESSION_SECRET,
    resave: false,
    saveUninitialized: false,
    })
);


//serve static assets only
app.use(express.static('public'));


//Mount auth routes at the ROOT
// app.use('/', require('./routes/auth'));
app.use("/", authRoutes);


app.use("/dashboard", dashboardRoutes);
app.use("/api", apiRoutes);
app.use("/products", productsRoutes);
app.use("/member", productsPageRoutes);
app.use("/cart", cartRoutes);

app.use("/member", discountPageRoutes);
// app.use("/discount", discountRoutes);
app.use("/discounts", discountRoutes);
app.use("/checkout", checkoutRoutes);
// app.use("/dashboard", (await import("./routes/dashboard.js")).default);
// app.use("/products", (await import("./routes/products.js")).default);
// app.use("/member", (await import("./routes/productsPage.js")).default);

// app.use('/dashboard', require('./routes/dashboard'));
// app.use('/products', require('./routes/products'));
// app.use('/member', require('./routes/productsPage'));


//feedback
app.use("/feedback", feedbackRoutes);
// app.use("/feedback", (await import("./routes/feedback.js")).default);

// app.use('/feedback', require('./routes/feedback'));


app.listen(PORT, () => {
    console.log(`Server running on port ${PORT}`);
});
