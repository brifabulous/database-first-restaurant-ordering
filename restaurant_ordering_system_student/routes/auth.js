// routes/auth.js
//to create register new users, login, logout
import express from "express";
import bcrypt from "bcryptjs";
import path from "path";
import { fileURLToPath } from "url";

import { prisma, Prisma } from "../config/prisma.js";
// import db from "../config/database.js";

const router = express.Router();

// const express = require('express');
// const bcrypt = require('bcryptjs');
// const db = require('../config/database');
// const router = express.Router();
// const path = require('path');

// Recreate __filename and __dirname for ES modules
// ES module equivalent of __dirname
const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);


// Redirect the home page to the appropriate page for the current session.
router.get("/", (req, res) => {
    if (req.session?.userId) {
        if (req.session.userRole === "ADMIN") {
            return res.redirect("/dashboard");
        }

        if (req.session.userRole === "USER") {
            return res.redirect("/member/products");
        }
    }

    return res.redirect("/login");
});


// Serve login page
router.get("/login", (req, res) => {
    res.sendFile(path.join(__dirname, "../views/login.html"));
});


// Serve register page
router.get("/register", (req, res) => {
    res.sendFile(path.join(__dirname, "../views/register.html"));
});


// Handle login
router.post("/login", async (req, res) => {
    try {
        const { email, password } = req.body;

        // Check required fields
        if (!email || !password) {
            return res.json({
                success: false,
                message: "Email and password are required"
            });
        }

        // Find member by email
        const user = await prisma.member.findUnique({
            where: {
                email: email
            },
            include: {
                member_role: true
            }
        });

        // User does not exist
        if (!user) {
            return res.json({
                success: false,
                message: "Invalid email or password"
            });
        }

        // Check password
        const isValidPassword = await bcrypt.compare(
            password,
            user.password_hash
        );

        if (!isValidPassword) {
            return res.json({
                success: false,
                message: "Invalid email or password"
            });
        }

        // Check that the user has a role
        if (user.member_role.length === 0) {
            return res.json({
                success: false,
                message: "User role not found"
            });
        }

        const role = user.member_role[0].role;

        // Create session
        req.session.userId = user.member_id;
        req.session.userRole = role;
        req.session.userName = user.username;
        req.session.email = user.email;

        // Determine redirect URL
        let redirectUrl;

        if (role === "ADMIN") {
            redirectUrl = "/dashboard";
        } else if (role === "USER") {
            redirectUrl = "/member/products";
        } else {
            redirectUrl = "/login";
        }

        return res.json({
            success: true,
            message: "Login successful",
            redirectUrl: redirectUrl,
            user: {
                id: user.member_id,
                name: user.username,
                email: user.email,
                role: role
            }
        });

    } catch (error) {
        console.error("Login error:", error);

        return res.status(500).json({
            success: false,
            message: "An error occurred during login"
        });
    }
});


// Handle registration
router.post("/register", async (req, res) => {
    try {
        const {
            username,
            email,
            password,
            first_name,
            last_name
        } = req.body;

        // Check required fields
        if (
            !username ||
            !email ||
            !password ||
            !first_name ||
            !last_name
        ) {
            return res.json({
                success: false,
                message: "All fields are required"
            });
        }

        // Check whether email already exists
        const existingMember = await prisma.member.findUnique({
            where: {
                email: email
            }
        });

        if (existingMember) {
            return res.json({
                success: false,
                message: "Email already registered"
            });
        }

        // Hash password
        const saltRounds = 10;

        const passwordHash = await bcrypt.hash(
            password,
            saltRounds
        );

        // Create member and role together
        const member = await prisma.member.create({
            data: {
                username: username,
                email: email,
                password_hash: passwordHash,
                first_name: first_name,
                last_name: last_name,

                member_role: {
                    create: {
                        role: "USER"
                    }
                }
            }
        });

        // Create session
        req.session.userId = member.member_id;
        req.session.userRole = "USER";
        req.session.userName = member.username;
        req.session.email = member.email;

        return res.json({
            success: true,
            message: "Registration successful",
            redirectUrl: "/member/products"
        });

    } catch (error) {

        console.error("Registration error:", error);

        // Prisma unique constraint error
        if (error instanceof Prisma.PrismaClientKnownRequestError) {

            if (error.code === "P2002") {
                return res.status(409).json({
                    success: false,
                    message: "Username or email already exists"
                });
            }
        }

        return res.status(500).json({
            success: false,
            message: "An error occurred during registration"
        });
    }
});


// Handle logout
router.get("/logout", (req, res) => {

    req.session.destroy((err) => {

        if (err) {
            console.error("Logout error:", err);
            return res.redirect("/dashboard");
        }

        res.redirect("/login");
    });

});


export default router;

// Serve login page
// router.get('/login', (req, res) => {
//     res.sendFile(path.join(__dirname, '../views/login.html'));
// });

// Serve register page
// router.get('/register', (req, res) => {
//     res.sendFile(path.join(__dirname, '../views/register.html'));
// });


// Handle login
// router.post('/login', async (req, res) => {
//     try {
//         const { email, password } = req.body;

//         if (!email || !password) {
//             return res.json({ success: false, message: 'Email and password are required' });
//         }

//         const query = 'SELECT m.member_id, m.username, m.password_hash, mr.role FROM member m JOIN member_role mr ON m.member_id = mr.member_id WHERE m.email = $1;'
//         const result = await db.query(query, [email]);

//         if (result.rows.length === 0) {
//             return res.json({ success: false, message: 'Invalid email or password' });
//         }

//         const user = result.rows[0];

//         // Check password
//         const isValidPassword = await bcrypt.compare(password, user.password_hash);
//         if (!isValidPassword) {
//             return res.json({ success: false, message: 'Invalid email or password' });
//         }

//         // Create session
//         req.session.userId = user.member_id;
//         req.session.userRole = user.role;
//         req.session.userName = user.username;
//         req.session.email = email;

//         // Determine redirect URL based on role

//         let redirectUrl;

//         if (user.role === 'ADMIN'){
//             redirectUrl = '/dashboard';
//         } else if (user.role === 'USER'){
//             redirectUrl = '/member/products';
//         } else {
//             redirectUrl = '/login';
//         }
        
//         res.json({ 
//             success: true, 
//             message: 'Login successful', 
//             redirectUrl: redirectUrl,
//             user: {
//                 id: user.member_id,
//                 name: user.username,
//                 email: user.email,
//                 role: user.role
//             }
//         });

//     } catch (error) {
//         res.json({ success: false, message: 'An error occurred during login' });
//     }
// });

// Handle registration
// router.post('/register', async (req, res) => {
//   try {
//     const {
//       username,
//       email,
//       password,
//       first_name,
//       last_name
//     } = req.body;

//     // 1. Validate required fields
//     if (!username || !email || !password || !first_name || !last_name) {
//       return res.json({
//         success: false,
//         message: 'All fields are required'
//       });
//     }

//     // 2. Check if email already exists
//     const checkEmailQuery = `
//       SELECT member_id
//       FROM member
//       WHERE email = $1
//     `;
//     const emailCheckResult = await db.query(checkEmailQuery, [email]);

//     if (emailCheckResult.rows.length > 0) {
//       return res.json({
//         success: false,
//         message: 'Email already registered'
//       });
//     }

//     // 3. Hash password using bcryptjs
//     const saltRounds = 10;
//     const passwordHash = await bcrypt.hash(password, saltRounds);

//     // 4. Insert into member table (ALL required fields)
//     const insertMemberQuery = `
//       INSERT INTO member (
//         username,
//         email,
//         password_hash,
//         first_name,
//         last_name
//       )
//       VALUES ($1, $2, $3, $4, $5)
//       RETURNING member_id
//     `;

//     const insertMemberResult = await db.query(insertMemberQuery, [
//       username,
//       email,
//       passwordHash,
//       first_name,
//       last_name
//     ]);

//     const memberId = insertMemberResult.rows[0].member_id;

//     // 5. Assign USER role in member_role ✅
//     const insertRoleQuery = `
//       INSERT INTO member_role (member_id, role)
//       VALUES ($1, 'USER')
//     `;
//     await db.query(insertRoleQuery, [memberId]);

//     // 6. Create session (same structure as login)
//     req.session.userId = memberId;
//     req.session.userRole = 'USER';
//     req.session.userName = username;
//     req.session.email = email;

//     // 7. Respond
//     res.json({
//       success: true,
//       message: 'Registration successful',
//       redirectUrl: '/member/products'
//     });

//   } catch (error) {
//     res.json({
//       success: false,
//       message: 'An error occurred during registration'
//     });
//   }
// });

// Handle logout
// router.get('/logout', (req, res) => {
//     req.session.destroy((err) => {
//         if (err) {
//             return res.redirect('/dashboard');
//         }
//         res.redirect('/login');
//     });
// });

// module.exports = router;