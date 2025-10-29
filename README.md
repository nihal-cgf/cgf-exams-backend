# API Caller Project

An Express.js API server that provides endpoints to fetch exams and generate exam links with Redis caching and token management.

## Features

- 🚀 **REST API** - GET and POST endpoints for exams
- 🔐 **Authentication** - Automatic token management with retry on expiration
- 💾 **Redis Caching** - Token caching with configurable expiration
- ✅ **Validation** - Comprehensive input validation with detailed error messages
- 📄 **Pagination** - Support for paginated exam results
- 🔄 **Auto-Retry** - Automatic token refresh on 401 errors
- 🛡️ **Security** - Input sanitization and validation
- ⚙️ **Environment Config** - Fully configurable via .env file

## Installation

```bash
npm install
```

## Prerequisites

- **Node.js** (v14 or higher)
- **Redis** server running on localhost:6379

### Install and Start Redis:

**macOS:**

```bash
brew install redis
brew services start redis
```

**Linux:**

```bash
sudo apt-get install redis-server
sudo systemctl start redis
```

## Configuration

1. Copy the example environment file:

```bash
cp .env.example .env
```

2. Edit `.env` with your credentials and API URLs:

### Environment Variables

#### Server Configuration

- `PORT` - Server port (default: 3000)

#### Redis Configuration

- `REDIS_HOST` - Redis server host (default: localhost)
- `REDIS_PORT` - Redis server port (default: 6379)
- `TOKEN_CACHE_KEY` - Key for storing token in Redis (default: auth_token)
- `TOKEN_CACHE_EXPIRY` - Token cache expiration in seconds (default: 3600)

#### API Authentication

- `API_USERNAME` - Username for API authentication (**required**)
- `API_PASSWORD` - Password for API authentication (**required**)

#### External API URLs

- `TOKEN_URL` - URL for authentication token endpoint (**required**)
- `EXAMS_URL` - URL for exams API endpoint (**required**)
- `EXAM_LINK_URL` - URL for exam link generation endpoint (**required**)

#### API Headers

- `API_ORIGIN` - Origin header for API requests (**required**)
- `API_REFERER` - Referer header for API requests (**required**)

#### Pagination Defaults

- `DEFAULT_PAGE` - Default page number (default: 1)
- `DEFAULT_PAGE_SIZE` - Default number of items per page (default: 10)
- `MAX_PAGE_SIZE` - Maximum allowed page size (default: 100)

## Usage

Start the server:

```bash
npm start
```

The server will validate all required environment variables on startup and display the configuration.

## API Endpoints

### 1. GET `/exams` - Fetch Exams

Retrieve a paginated list of exams.

**Query Parameters:**

- `page` (optional) - Page number (default: 1)
- `page_size` (optional) - Number of items per page (default: 10, max: 100)

**Example:**

```bash
# Get first page with default size
curl http://localhost:3000/exams

# Get page 2 with 20 items
curl "http://localhost:3000/exams?page=2&page_size=20"
```

**Response:** Returns exam data from the external API

### 2. POST `/exam-link` - Generate Exam Link

Generate an embeddable exam link for a student.

**Request Body:**

```json
{
  "examId": "35d289c3-31c5-4977-bd47-8980db3aeae3",
  "studentId": "7376111911",
  "mobileNumber": "7376111911",
  "studentName": "Nihal Arya"
}
```

**Validation Rules:**

- `examId` - Required, must be a valid UUID
- `studentId` - Required, alphanumeric (max 50 chars)
- `mobileNumber` - Required, valid phone number
- `studentName` - Required, 2-100 characters, letters only

**Example:**

```bash
curl -X POST http://localhost:3000/exam-link \
  -H "Content-Type: application/json" \
  -d '{
    "examId": "35d289c3-31c5-4977-bd47-8980db3aeae3",
    "studentId": "7376111911",
    "mobileNumber": "7376111911",
    "studentName": "Nihal Arya"
  }'
```

**Response:** Returns exam link data from the external API

## Error Handling

The API includes comprehensive error handling:

- **400 Bad Request** - Invalid input or validation errors
- **401 Unauthorized** - Automatically handled with token refresh
- **500 Internal Server Error** - Server or external API errors

Example error response:

```json
{
  "error": "Validation failed",
  "errors": [
    "examId must be a valid UUID",
    "studentName must be at least 2 characters long"
  ]
}
```

## Token Management

- Tokens are cached in Redis with automatic expiration
- Falls back to in-memory cache if Redis is unavailable
- Automatically refreshes expired tokens on 401 errors
- Retries failed requests with new token

## Deployment

For production deployment, see the `server-scripts/` directory which contains:

- **nginx.conf** - Nginx reverse proxy configuration
- **apache.conf** - Apache reverse proxy configuration
- **ecosystem.config.js** - PM2 process manager configuration
- **deploy.sh** - Automated deployment script
- **status.sh** - Server health check script
- **SETUP_GUIDE.md** - Complete deployment guide

### Quick Deployment

```bash
# Using the deployment script
cd server-scripts
./deploy.sh production

# Or manually with PM2
pm2 start server-scripts/ecosystem.config.js --env production

# Check server status
./status.sh
```

For detailed deployment instructions, see **`server-scripts/SETUP_GUIDE.md`**.

## Development

### Project Structure

```
api-caller-project/
├── index.js              # Main application file
├── package.json          # Dependencies
├── .env                  # Environment variables (not in git)
├── .env.example          # Example environment file
├── logs/                 # Application logs
├── server-scripts/       # Deployment configurations
│   ├── nginx.conf        # Nginx configuration
│   ├── apache.conf       # Apache configuration
│   ├── ecosystem.config.js # PM2 configuration
│   ├── deploy.sh         # Deployment script
│   ├── status.sh         # Status check script
│   ├── SETUP_GUIDE.md    # Full deployment guide
│   └── README.md         # Server scripts documentation
└── README.md             # This file
```

### Dependencies

- `express` - Web framework
- `axios` - HTTP client
- `redis` - Redis client
- `validator` - Input validation
- `form-data` - Multipart form data
- `dotenv` - Environment variable management

## Security

- Input validation and sanitization
- Environment-based configuration
- Secure credential management via .env
- Protection against XSS and injection attacks

## License

ISC
