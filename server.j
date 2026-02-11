// ===== IMPORTS =====
require("dotenv").config({ path: __dirname + "/.env" });
const express = require("express");
const session = require("express-session");
const mongoose = require("mongoose");
const bcrypt = require("bcryptjs");
const cors = require("cors");
const path = require("path");
const multer = require("multer");

const storage = multer.diskStorage({
  destination: (req, file, cb) => {
    cb(null, "uploads/");
  },
  filename: (req, file, cb) => {
    const ext = file.originalname.split(".").pop();
    cb(null, Date.now() + "." + ext);
  }
});

const upload = multer({ storage });

const User = require("./models/User");

// ===== APP INIT =====
const app = express();

// ===== DATABASE =====
mongoose
  .connect(process.env.MONGO_URI)
  .then(() => console.log("✅ MongoDB connected"))
  .catch(err => console.error("❌ MongoDB error:", err));

// ===== MIDDLEWARE =====
app.use(cors());
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

app.use("/uploads", express.static("uploads"));

app.use(
  session({
    secret: "liwz_super_secret_key",
    resave: false,
    saveUninitialized: false,
  })
);

// ===== STATIC FILES =====
app.use(express.static(path.join(__dirname, "public")));
app.use("/uploads", express.static("uploads"));

// ===== HOME PAGE =====
app.get("/", (req, res) => {
res.send(`
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8" />
<title>Liwz Dating Site</title>
<meta name="viewport" content="width=device-width, initial-scale=1.0" />
<style>
* { box-sizing: border-box; }
body {
margin: 0;
min-height: 100vh;
display: flex;
align-items: center;
justify-content: center;
background: linear-gradient(135deg, #ff4fa3, #4facfe);
font-family: Arial, sans-serif;
color: white;
}
.container {
width: 100%;
max-width: 420px;
padding: 24px;
text-align: center;
}
h1 { font-size: 42px; margin-bottom: 10px; }
p { font-size: 18px; margin-bottom: 40px; }
.buttons {
display: flex;
flex-direction: column;
gap: 18px;
}
.btn {
padding: 18px;
font-size: 20px;
border-radius: 30px;
text-decoration: none;
font-weight: bold;
}
.btn-signup { background: white; color: #ff4fa3; }
.btn-login { border: 2px solid white; color: white; }
</style>
</head>
<body>
<div class="container">
<h1>Welcome to Liwz 💖</h1>
<p>The dating website where love starts</p>
<div class="buttons">
<a href="/signup" class="btn btn-signup">Get Started — Sign Up</a>
<a href="/login" class="btn btn-login">Login</a>
</div>
</div>
</body>
</html>
`);
});

// ===== SIGNUP PAGE =====
app.get("/signup", (req, res) => {
res.send(`
<!DOCTYPE html>
<html>
<head>
<title>Sign Up - Liwz</title>
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<style>
body {
margin: 0;
min-height: 100vh;
display: flex;
align-items: center;
justify-content: center;
background: linear-gradient(135deg, #ff4fa3, #4facfe);
font-family: Arial, sans-serif;
}
.box {
max-width: 380px;
background: white;
padding: 30px;
border-radius: 25px;
}
input, button {
width: 100%;
padding: 15px;
margin-bottom: 15px;
border-radius: 20px;
border: 1px solid #ddd;
}
button {
background: #ff4fa3;
color: white;
font-size: 18px;
border: none;
}
</style>
</head>
<body>
<form class="box" method="POST" action="/signup">
<h2>Create Account 💖</h2>
<input type="email" name="email" placeholder="Email" required />
<input type="password" name="password" placeholder="Password" required />
<button type="submit">Sign Up</button>
</form>
</body>
</html>
`);
});

// ===== SIGNUP POST =====
app.post("/signup", async (req, res) => {
const { email, password } = req.body;

if (!email || !password) return res.send("All fields required");

const exists = await User.findOne({ email });
if (exists) return res.send("Email already registered");

const hashed = await bcrypt.hash(password, 10);

await new User({ email, password: hashed }).save();
res.redirect("/setup-profile");
});

// ===== PROFILE SETUP =====
app.get("/setup-profile", (req, res) => {
res.send(`
<!DOCTYPE html>
<html>
<head>
<title>Profile Setup</title>
<meta name="viewport" content="width=device-width, initial-scale=1">
<style>
body {
margin: 0;
min-height: 100vh;
display: flex;
align-items: center;
justify-content: center;
background: linear-gradient(135deg, #ff4fa3, #4facfe);
font-family: Arial, sans-serif;
}
.box {
background: white;
padding: 30px;
border-radius: 25px;
max-width: 380px;
}
input, select, button {
width: 100%;
padding: 15px;
margin-bottom: 15px;
border-radius: 20px;
border: 1px solid #ddd;
}
button {
background: #ff4fa3;
color: white;
border: none;
}
</style>
</head>
<body>
<div class="box">
<form method="POST" action="/setup-profile">
<input name="name" placeholder="Your name" required />
<input type="date" name="dob" required />
<select name="gender" required>
<option value="">Select gender</option>
<option value="male">Male</option>
<option value="female">Female</option>
<option value="other">Other</option>
</select>
<button>Continue</button>
</form>
</div>
</body>
</html>
`);
});

app.post("/setup-profile", async (req, res) => {
const user = await User.findOne().sort({ _id: -1 });
if (user) {
user.name = req.body.name;
user.dob = req.body.dob;
user.gender = req.body.gender;
await user.save();
}
res.redirect("/interests");
});

// ===== INTERESTS =====
app.get("/interests", (req, res) => {
res.send(`
<!DOCTYPE html>
<html>
<head>
<title>Interests</title>
<meta name="viewport" content="width=device-width, initial-scale=1">
<style>
body {
margin: 0;
min-height: 100vh;
display: flex;
align-items: center;
justify-content: center;
background: linear-gradient(135deg, #ff4fa3, #4facfe);
font-family: Arial, sans-serif;
}
.box {
background: white;
padding: 30px;
border-radius: 25px;
max-width: 380px;
}
button {
width: 100%;
padding: 15px;
background: #ff4fa3;
color: white;
border: none;
border-radius: 30px;
}
</style>
</head>
<body>
<div class="box">
<form method="POST" action="/interests">
<label><input type="radio" name="interestedIn" value="male" required> Men</label><br>
<label><input type="radio" name="interestedIn" value="female"> Women</label><br>
<label><input type="radio" name="interestedIn" value="both"> Both</label>
<button>Continue</button>
</form>
</div>
</body>
</html>
`);
});

app.post("/interests", async (req, res) => {
const user = await User.findOne().sort({ _id: -1 });
if (user) {
user.interestedIn = req.body.interestedIn;
await user.save();
}
res.redirect("/upload-photo");
});

// ===== UPLOAD PHOTO =====
app.get("/upload-photo", (req, res) => {
res.send(`
<!DOCTYPE html>
<html>
<head>
<title>Upload Photo</title>
<meta name="viewport" content="width=device-width, initial-scale=1">
<style>
body {
margin: 0;
min-height: 100vh;
display: flex;
align-items: center;
justify-content: center;
background: linear-gradient(135deg, #ff4fa3, #4facfe);
font-family: Arial, sans-serif;
}
.box {
background: white;
padding: 30px;
border-radius: 25px;
max-width: 380px;
}
button {
width: 100%;
padding: 15px;
background: #ff4fa3;
color: white;
border: none;
border-radius: 30px;
}
</style>
</head>
<body>
<div class="box">
<form method="POST" action="/upload-photo" enctype="multipart/form-data">
<input type="file" name="photo" required />
<button>Finish</button>
</form>
</div>
</body>
</html>
`);
});

app.post("/upload-photo", upload.single("photo"), async (req, res) => {
const user = await User.findOne().sort({ _id: -1 });
if (user) {
user.photo = req.file.path;
await user.save();
}
res.redirect("/dashboard");
});

// ===== LOGIN =====
app.get("/login", (req, res) => {
res.send(`
<!DOCTYPE html>
<html>
<head>
<title>Login</title>
<style>
body {
margin: 0;
min-height: 100vh;
display: flex;
align-items: center;
justify-content: center;
background: linear-gradient(135deg, #ff4fa3, #4facfe);
font-family: Arial, sans-serif;
}
.box {
background: white;
padding: 30px;
border-radius: 25px;
max-width: 380px;
}
input, button {
width: 100%;
padding: 15px;
margin-bottom: 15px;
border-radius: 20px;
}
button {
background: #ff4fa3;
color: white;
border: none;
}
</style>
</head>
<body>
<div class="box">
<form method="POST" action="/login">
<input name="username" placeholder="Email" required />
<input type="password" name="password" placeholder="Password" required />
<button>Login</button>
</form>
</div>
</body>
</html>
`);
});

app.post("/login", async (req, res) => {
const user = await User.findOne({ email: req.body.username });
if (!user) return res.send("User not found");

const ok = await bcrypt.compare(req.body.password, user.password);
if (!ok) return res.send("Wrong password");

res.redirect("/dashboard");
});

// ===== DASHBOARD =====
app.get("/dashboard", async (req, res) => {
  const user = await User.findOne().sort({ _id: -1 });

  res.send(`
<!DOCTYPE html>
<html>
<head>
<title>Liwz Dashboard</title>
<meta name="viewport" content="width=device-width, initial-scale=1">
<style>
body {
margin: 0;
min-height: 100vh;
background: linear-gradient(135deg, #ff4fa3, #4facfe);
font-family: Arial, sans-serif;
color: white;
}

.header {
display: flex;
justify-content: space-between;
align-items: center;
padding: 20px;
}

.menu {
font-size: 24px;
cursor: pointer;
}

.profile-pic {
width: 70px;
height: 70px;
border-radius: 50%;
object-fit: cover;
border: 3px solid white;
}

.main {
text-align: center;
padding: 20px;
}

h2 {
margin: 10px 0 5px;
}

.buttons {
position: fixed;
bottom: 0;
left: 0;
right: 0;
background: rgba(255,255,255,0.2);
display: flex;
justify-content: space-around;
padding: 15px 0;
}

.buttons a {
color: white;
text-decoration: none;
font-size: 22px;
}
</style>
</head>

<body>

<div class="header">
<a href="/menu" class="menu">☰</a>
<img src="/${user?.photo || "uploads/default.png"}" class="profile-pic">
</div>

<div class="main">
<h2>${user?.name || "Welcome"} 💖</h2>
<p>${user?.gender || ""}</p>
</div>

<div class="buttons">
<a href="/profile">👤</a>
<a href="/discover">❤️</a>
<a href="/messages">💬</a>
<a href="/notifications">🔔</a>
</div>

</body>
</html>
`);
});

app.get("/profile", async (req, res) => {
  const user = await User.findOne().sort({ _id: -1 });

  res.send(`
<!DOCTYPE html>
<html>
<head>
<title>My Profile</title>
<meta name="viewport" content="width=device-width, initial-scale=1">
<style>
body {
margin: 0;
min-height: 100vh;
background: linear-gradient(135deg, #ff4fa3, #4facfe);
font-family: Arial, sans-serif;
color: white;
display: flex;
align-items: center;
justify-content: center;
}

.card {
background: rgba(255,255,255,0.18);
padding: 35px;
border-radius: 30px;
width: 90%;
max-width: 380px;
text-align: center;
}

img {
width: 120px;
height: 120px;
border-radius: 50%;
object-fit: cover;
border: 4px solid white;
margin-bottom: 15px;
}

.stat {
display: flex;
justify-content: space-around;
margin: 20px 0;
}

button {
width: 100%;
padding: 14px;
margin-top: 10px;
border-radius: 25px;
border: none;
font-size: 16px;
font-weight: bold;
}

.edit { background: white; color: #ff4fa3; }
.photo { background: transparent; color: white; border: 2px solid white; }
.logout { background: rgba(0,0,0,0.3); color: white; }
</style>
</head>

<body>
<div class="card">

<img src="/${user?.photo || "uploads/default.png"}">

<h2>${user?.name || ""} 💖</h2>
<p>DOB: ${user?.dob || ""}</p>
<p>Gender: ${user?.gender || ""}</p>
<p>Interested in: ${user?.interestedIn || ""}</p>

<div class="stat">
<div>
<strong>0</strong><br>Followers
</div>
<div>
<strong>0</strong><br>Following
</div>
</div>

<button class="edit" onclick="location.href='/edit-profile'">Edit Profile</button>
<button class="photo" onclick="location.href='/upload-photo'">Change Photo</button>
<button class="logout" onclick="location.href='/logout'">Logout</button>

</div>
</body>
</html>
`);
});

app.get("/discover", (req, res) => res.send("Discover / Like page"));
app.get("/messages", (req, res) => res.send("Messages page"));
app.get("/notifications", (req, res) => res.send("Notifications page"));
app.get("/menu", (req, res) => res.send("Menu page"));

// ===== SERVER =====
const PORT = 3000;
app.listen(PORT, () => {
console.log("🔥 Liwz running on http://localhost:3000");
});
