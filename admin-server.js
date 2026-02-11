require("dotenv").config();
console.log("Using mongoose from:", require.resolve("mongoose"));

const express = require("express");
const mongoose = require("mongoose");
const session = require("express-session");
const http = require("http");
const { Server } = require("socket.io");

/* ✅ CORRECT MODEL IMPORT */
const User = require("./models/User");

const app = express();
const server = http.createServer(app);
const io = new Server(server);

/* ================= MONGOOSE SETTINGS ================= */

mongoose.set("strictQuery", false);
mongoose.set("bufferCommands", false);

mongoose.connection.on("connected", () => {
  console.log("📦 Mongoose readyState:", mongoose.connection.readyState);
});

mongoose.connection.on("error", (err) => {
  console.error("MongoDB Error:", err);
});

/* ================= MIDDLEWARE ================= */

app.set("trust proxy", 1);

app.use(express.urlencoded({ extended: true }));
app.use(express.json());

app.use(
  session({
    secret: "lwiz-admin-secret",
    resave: false,
    saveUninitialized: false,
    cookie: {
      secure: false,
      httpOnly: true,
      maxAge: 1000 * 60 * 60 * 2
    }
  })
);

/* ================= ADMIN AUTH ================= */

function requireAdmin(req, res, next) {
  if (!req.session.admin) return res.redirect("/admin-login");
  next();
}

/* ================= SOCKET ================= */

io.on("connection", () => {
  console.log("Admin Connected");
});

/* ================= LOGIN ================= */

app.get("/admin-login", (req, res) => {
  res.send(`
  <style>
  body{
    font-family:Arial;
    background:linear-gradient(135deg,#ff4fa3,#4f7bff);
    display:flex;
    justify-content:center;
    align-items:center;
    height:100vh;
    color:white;
  }
  .card{
    background:white;
    color:black;
    padding:50px;
    border-radius:25px;
    width:380px;
    text-align:center;
  }
  input{
    width:100%;
    padding:14px;
    margin:14px 0;
    border-radius:10px;
    border:1px solid #ccc;
    font-size:16px;
  }
  button{
    width:100%;
    padding:14px;
    background:#ff4fa3;
    color:white;
    border:none;
    border-radius:10px;
    cursor:pointer;
    font-size:16px;
  }
  </style>
  <div class="card">
    <h2 style="font-size:26px;">LWIZ ADMIN</h2>
    <form method="POST">
      <input name="email" placeholder="Admin Email" required/>
      <input name="password" type="password" placeholder="Password" required/>
      <button>Login</button>
    </form>
  </div>
  `);
});

app.post("/admin-login", (req, res) => {
  const { email, password } = req.body;

  if (
    email?.trim() === process.env.ADMIN_EMAIL?.trim() &&
    password?.trim() === process.env.ADMIN_PASSWORD?.trim()
  ) {
    req.session.admin = true;
    return res.redirect("/admin-dashboard");
  }

  res.send("Invalid Credentials");
});

/* ================= DASHBOARD ================= */

app.get("/admin-dashboard", requireAdmin, async (req, res) => {
  try {
    if (mongoose.connection.readyState !== 1) {
      return res.send("Database not ready. Please refresh.");
    }

    const totalUsers = await User.countDocuments();
    const onlineUsers = await User.countDocuments({ online: true });

    const totalMatchesAgg = await User.aggregate([
      { $project: { count: { $size: { $ifNull: ["$matches", []] } } } },
      { $group: { _id: null, total: { $sum: "$count" } } }
    ]);

    const totalMatches = totalMatchesAgg[0]?.total || 0;

    res.send(`
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
    <style>
    body{margin:0;font-family:Arial;background:#f5f6fa}
    .sidebar{
      position:fixed;
      width:240px;
      height:100vh;
      background:linear-gradient(180deg,#ff4fa3,#4f7bff);
      padding:25px;
      color:white;
      font-size:18px;
    }
    .sidebar a{
      display:block;
      color:white;
      text-decoration:none;
      margin:18px 0;
    }
    .content{
      margin-left:260px;
      padding:40px;
    }
    .cards{
      display:flex;
      gap:25px;
    }
    .card{
      background:white;
      padding:30px;
      border-radius:20px;
      flex:1;
      box-shadow:0 10px 25px rgba(0,0,0,.1);
      text-align:center;
    }
    .card h2{font-size:28px;}
    </style>

    <div class="sidebar">
      <h2>LWIZ ADMIN</h2>
      <a href="/admin-dashboard">Dashboard</a>
      <a href="/admin-users">Users</a>
      <a href="/admin-reports">Reports</a>
      <a href="/admin-photos">Photos</a>
      <a href="/admin-logout">Logout</a>
    </div>

    <div class="content">
      <h1 style="font-size:30px;">Dashboard Overview</h1>

      <div class="cards">
        <div class="card">
          <h3>Total Users</h3>
          <h2>${totalUsers}</h2>
        </div>

        <div class="card">
          <h3>Online Users</h3>
          <h2>${onlineUsers}</h2>
        </div>

        <div class="card">
          <h3>Total Matches</h3>
          <h2>${totalMatches}</h2>
        </div>
      </div>

      <br><br>
      <canvas id="chart"></canvas>
    </div>

    <script>
    const ctx=document.getElementById('chart');
    new Chart(ctx,{
      type:'bar',
      data:{
        labels:['Users','Online','Matches'],
        datasets:[{
          label:'LWIZ Stats',
          data:[${totalUsers},${onlineUsers},${totalMatches}],
          borderWidth:1
        }]
      }
    });
    </script>
    `);

  } catch (err) {
    console.error(err);
    res.send("Database error: " + err.message);
  }
});

/* ================= LOGOUT ================= */

app.get("/admin-logout", (req, res) => {
  req.session.destroy(() => {
    res.redirect("/admin-login");
  });
});

/* ================= START SERVER ================= */

async function startServer() {
  try {
    const PORT = process.env.PORT || 5001;

    await mongoose.connect(process.env.MONGO_URI, {
      serverSelectionTimeoutMS: 10000,
      socketTimeoutMS: 45000
    });

    console.log("✅ Admin Connected To lwiz Database");

    server.listen(PORT, () => {
      console.log("🚀 Admin running on port " + PORT);
    });

  } catch (err) {
    console.error("❌ DB Connection Error:", err);
    process.exit(1);
  }
}

startServer();
