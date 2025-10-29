require("dotenv").config();

const express = require("express");
const axios = require("axios");
const FormData = require("form-data");
const redis = require("redis");
const validator = require("validator");
const app = express();

// Configuration from environment variables
const PORT = process.env.PORT || 3000;
const REDIS_HOST = process.env.REDIS_HOST || "localhost";
const REDIS_PORT = process.env.REDIS_PORT || 6379;
const TOKEN_CACHE_KEY = process.env.TOKEN_CACHE_KEY || "auth_token";
const TOKEN_CACHE_EXPIRY = parseInt(process.env.TOKEN_CACHE_EXPIRY) || 3600;
const API_USERNAME = process.env.API_USERNAME;
const API_PASSWORD = process.env.API_PASSWORD;
const TOKEN_URL = process.env.TOKEN_URL;
const EXAMS_URL = process.env.EXAMS_URL;
const EXAM_LINK_URL = process.env.EXAM_LINK_URL;
const API_ORIGIN = process.env.API_ORIGIN;
const API_REFERER = process.env.API_REFERER;
const DEFAULT_PAGE = parseInt(process.env.DEFAULT_PAGE) || 1;
const DEFAULT_PAGE_SIZE = parseInt(process.env.DEFAULT_PAGE_SIZE) || 10;
const MAX_PAGE_SIZE = parseInt(process.env.MAX_PAGE_SIZE) || 100;

// Middleware to parse JSON
app.use(express.json());

// Middleware for handling JSON parse errors
app.use((err, req, res, next) => {
  if (err instanceof SyntaxError && err.status === 400 && "body" in err) {
    return res.status(400).json({
      error: "Invalid JSON",
      message: "Request body contains invalid JSON",
    });
  }
  next(err);
});

// Redis client setup
const redisClient = redis.createClient({
  socket: {
    host: REDIS_HOST,
    port: parseInt(REDIS_PORT),
  },
});

// Redis error handling
redisClient.on("error", (err) => {
  console.error("Redis error:", err.message);
});

redisClient.on("connect", () => {
  console.log("Connected to Redis");
});

// Connect to Redis
(async () => {
  try {
    await redisClient.connect();
  } catch (err) {
    console.error("Failed to connect to Redis:", err.message);
  }
})();

// Fallback in-memory cache if Redis is unavailable
let inMemoryToken = null;

// Validation helper functions
function validateExamLinkData(data) {
  const errors = [];

  // Validate examId (should be a valid UUID)
  if (!data.examId) {
    errors.push("examId is required");
  } else if (typeof data.examId !== "string") {
    errors.push("examId must be a string");
  } else {
    const sanitizedExamId = validator.escape(data.examId.trim());
    if (!validator.isUUID(sanitizedExamId)) {
      errors.push("examId must be a valid UUID");
    }
  }

  // Validate studentId
  if (!data.studentId) {
    errors.push("studentId is required");
  } else if (typeof data.studentId !== "string") {
    errors.push("studentId must be a string");
  } else if (data.studentId.trim() === "") {
    errors.push("studentId must be a non-empty string");
  } else if (data.studentId.length > 50) {
    errors.push("studentId must not exceed 50 characters");
  } else if (!validator.isAlphanumeric(data.studentId.replace(/[\s-_]/g, ""))) {
    errors.push(
      "studentId must contain only alphanumeric characters, spaces, hyphens, or underscores"
    );
  }

  // Validate mobileNumber (should be numeric and typically 10 digits)
  if (!data.mobileNumber) {
    errors.push("mobileNumber is required");
  } else if (typeof data.mobileNumber !== "string") {
    errors.push("mobileNumber must be a string");
  } else {
    const cleanedNumber = data.mobileNumber.replace(/[\s-()]/g, "");
    if (!validator.isMobilePhone(cleanedNumber, "any", { strictMode: false })) {
      errors.push("mobileNumber must be a valid phone number");
    }
  }

  // Validate studentName
  if (!data.studentName) {
    errors.push("studentName is required");
  } else if (typeof data.studentName !== "string") {
    errors.push("studentName must be a string");
  } else if (data.studentName.trim() === "") {
    errors.push("studentName must be a non-empty string");
  } else if (data.studentName.trim().length < 2) {
    errors.push("studentName must be at least 2 characters long");
  } else if (data.studentName.length > 100) {
    errors.push("studentName must not exceed 100 characters");
  } else if (!validator.matches(data.studentName, /^[a-zA-Z\s.'-]+$/)) {
    errors.push(
      "studentName must contain only letters, spaces, and common name characters (. ' -)"
    );
  }

  return {
    isValid: errors.length === 0,
    errors,
  };
}

// Helper function to get token from cache (Redis or fallback to in-memory)
async function getCachedToken() {
  try {
    if (redisClient.isOpen) {
      const token = await redisClient.get(TOKEN_CACHE_KEY);
      return token;
    }
  } catch (err) {
    console.error("Error getting token from Redis:", err.message);
  }
  // Fallback to in-memory cache
  return inMemoryToken;
}

// Helper function to set token in cache (Redis and in-memory)
async function setCachedToken(token) {
  try {
    if (redisClient.isOpen) {
      // Store token in Redis with expiration from env
      await redisClient.setEx(TOKEN_CACHE_KEY, TOKEN_CACHE_EXPIRY, token);
      console.log(`Token stored in Redis (expires in ${TOKEN_CACHE_EXPIRY}s)`);
    }
  } catch (err) {
    console.error("Error setting token in Redis:", err.message);
  }
  // Always store in in-memory cache as fallback
  inMemoryToken = token;
}

// Function to get authentication token
async function getAuthToken() {
  if (!API_USERNAME || !API_PASSWORD) {
    throw new Error(
      "API_USERNAME and API_PASSWORD must be set in environment variables"
    );
  }

  const formData = new FormData();
  formData.append("username", API_USERNAME);
  formData.append("password", API_PASSWORD);

  const tokenResponse = await axios.post(TOKEN_URL, formData, {
    headers: {
      ...formData.getHeaders(),
      Accept: "application/json, text/plain, */*",
      Origin: API_ORIGIN,
      Referer: API_REFERER,
    },
  });

  return tokenResponse.data.access_token;
}

// Function to fetch exams using a token
async function fetchExams(
  token,
  page = DEFAULT_PAGE,
  pageSize = DEFAULT_PAGE_SIZE
) {
  return await axios.get(
    `${EXAMS_URL}?page=${page}&page_size=${pageSize}&status=2`,
    {
      headers: {
        Accept: "application/json, text/plain, */*",
        Authorization: `Bearer ${token}`,
        Origin: API_ORIGIN,
        Referer: API_REFERER,
      },
    }
  );
}

// Function to get embeddable exam link using a token
async function getExamLink(token, examData) {
  return await axios.post(EXAM_LINK_URL, examData, {
    headers: {
      Authorization: `Bearer ${token}`,
      "Content-Type": "application/json",
    },
  });
}

// /exams endpoint that fetches exams from the external API
app.get("/exams", async (req, res) => {
  try {
    // Extract pagination parameters from query string
    const pageRaw = req.query.page;
    const pageSizeRaw = req.query.page_size;

    // Validate and parse page parameter
    if (pageRaw && !validator.isInt(pageRaw.toString(), { min: 1 })) {
      return res.status(400).json({
        error: "Invalid page parameter",
        message: "Page must be a positive integer",
      });
    }

    // Validate and parse page_size parameter
    if (
      pageSizeRaw &&
      !validator.isInt(pageSizeRaw.toString(), { min: 1, max: MAX_PAGE_SIZE })
    ) {
      return res.status(400).json({
        error: "Invalid page_size parameter",
        message: `Page size must be an integer between 1 and ${MAX_PAGE_SIZE}`,
      });
    }

    const page = parseInt(pageRaw) || DEFAULT_PAGE;
    const pageSize = parseInt(pageSizeRaw) || DEFAULT_PAGE_SIZE;

    console.log("Fetching exams - Page:", page, "PageSize:", pageSize);

    // Step 1: Use cached token if available, otherwise get a new one
    let token = await getCachedToken();
    if (!token) {
      console.log("No cached token, fetching new token...");
      token = await getAuthToken();
      await setCachedToken(token);
      console.log("Token cached successfully");
    }

    // Step 2: Try to fetch exams with the cached token
    try {
      const examsResponse = await fetchExams(token, page, pageSize);
      res.json(examsResponse.data);
    } catch (error) {
      // Step 3: If we get a 401, refresh the token and retry
      if (error.response && error.response.status === 401) {
        console.log("Token expired (401), fetching new token...");
        token = await getAuthToken();
        await setCachedToken(token);
        console.log("New token cached, retrying exams API...");

        // Retry with the new token
        const examsResponse = await fetchExams(token, page, pageSize);
        res.json(examsResponse.data);
      } else {
        // If it's not a 401, throw the error to be caught by outer catch
        throw error;
      }
    }
  } catch (error) {
    console.error("Error fetching exams:", error.message);
    res.status(500).json({
      error: "Failed to fetch exams",
      message: error.message,
    });
  }
});

// /exam-link endpoint to get embeddable exam link
app.post("/exam-link", async (req, res) => {
  try {
    // Extract exam details from request body
    const { examId, studentId, mobileNumber, studentName } = req.body;

    // Validate the input data
    const validation = validateExamLinkData({
      examId,
      studentId,
      mobileNumber,
      studentName,
    });

    if (!validation.isValid) {
      return res.status(400).json({
        error: "Validation failed",
        errors: validation.errors,
      });
    }

    // Prepare exam data (trim strings to remove extra whitespace)
    const examData = {
      examId: examId.trim(),
      studentId: studentId.trim(),
      mobileNumber: mobileNumber.trim(),
      studentName: studentName.trim(),
    };

    // Step 1: Use cached token if available, otherwise get a new one
    let token = await getCachedToken();
    if (!token) {
      console.log("No cached token, fetching new token...");
      token = await getAuthToken();
      await setCachedToken(token);
      console.log("Token cached successfully");
    }

    // Step 2: Try to get exam link with the cached token
    try {
      const examLinkResponse = await getExamLink(token, examData);
      res.json(examLinkResponse.data);
    } catch (error) {
      // Step 3: If we get a 401, refresh the token and retry
      if (error.response && error.response.status === 401) {
        console.log("Token expired (401), fetching new token...");
        token = await getAuthToken();
        await setCachedToken(token);
        console.log("New token cached, retrying exam link API...");

        // Retry with the new token
        const examLinkResponse = await getExamLink(token, examData);
        res.json(examLinkResponse.data);
      } else {
        // If it's not a 401, throw the error to be caught by outer catch
        throw error;
      }
    }
  } catch (error) {
    console.error("Error getting exam link:", error.message);
    res.status(500).json({
      error: "Failed to get exam link",
      message: error.message,
    });
  }
});

// Validate required environment variables on startup
function validateEnvVariables() {
  const required = [
    "API_USERNAME",
    "API_PASSWORD",
    "TOKEN_URL",
    "EXAMS_URL",
    "EXAM_LINK_URL",
    "API_ORIGIN",
    "API_REFERER",
  ];

  const missing = required.filter((key) => !process.env[key]);

  if (missing.length > 0) {
    console.error("❌ Missing required environment variables:");
    missing.forEach((key) => console.error(`   - ${key}`));
    console.error("\nPlease create a .env file with all required variables.");
    process.exit(1);
  }
}

// Start the server
validateEnvVariables();

app.listen(PORT, () => {
  console.log(`\n✅ Server is running on http://localhost:${PORT}`);
  console.log(`\nAvailable endpoints:`);
  console.log(`  GET  http://localhost:${PORT}/exams`);
  console.log(`  POST http://localhost:${PORT}/exam-link`);
  console.log(`\nConfiguration:`);
  console.log(`  Redis: ${REDIS_HOST}:${REDIS_PORT}`);
  console.log(`  Token Cache Expiry: ${TOKEN_CACHE_EXPIRY}s`);
  console.log(`  Default Page Size: ${DEFAULT_PAGE_SIZE}`);
  console.log(`  Max Page Size: ${MAX_PAGE_SIZE}\n`);
});

// Graceful shutdown
process.on("SIGINT", async () => {
  console.log("\nShutting down gracefully...");
  try {
    if (redisClient.isOpen) {
      await redisClient.quit();
      console.log("Redis connection closed");
    }
  } catch (err) {
    console.error("Error closing Redis connection:", err.message);
  }
  process.exit(0);
});
