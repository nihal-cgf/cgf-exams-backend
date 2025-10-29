/**
 * PM2 Ecosystem Configuration File
 *
 * This file defines how PM2 should run and manage the application.
 *
 * Usage:
 *   pm2 start ecosystem.config.js
 *   pm2 start ecosystem.config.js --env production
 */

module.exports = {
  apps: [
    {
      // Application name
      name: "api-caller",

      // Script to run
      script: "./index.js",

      // Number of instances (use 'max' for all CPU cores)
      instances: 1,

      // Execution mode: 'cluster' or 'fork'
      exec_mode: "fork",

      // Watch for file changes (disable in production)
      watch: false,

      // Ignore these files/directories for watch
      ignore_watch: ["node_modules", "logs", ".git", ".env"],

      // Maximum memory restart threshold (restart if exceeded)
      max_memory_restart: "500M",

      // Environment variables for all environments
      env: {
        NODE_ENV: "development",
        PORT: 3000,
      },

      // Environment variables for production
      env_production: {
        NODE_ENV: "production",
        PORT: 3000,
      },

      // Logging
      error_file: "./logs/error.log",
      out_file: "./logs/output.log",
      log_date_format: "YYYY-MM-DD HH:mm:ss Z",

      // Merge logs from all instances
      merge_logs: true,

      // Auto restart settings
      autorestart: true,

      // Max number of restart retries
      max_restarts: 10,

      // Minimum uptime before considering the app stable
      min_uptime: "10s",

      // Time to wait before restarting after a crash
      restart_delay: 4000,

      // Kill timeout (time to wait before force killing)
      kill_timeout: 5000,

      // Listen timeout (time to wait for app to be ready)
      listen_timeout: 10000,

      // Graceful shutdown
      wait_ready: false,

      // Exponential backoff restart delay
      exp_backoff_restart_delay: 100,

      // Time (ms) to consider app as crashed if restarted too many times
      min_uptime_threshold: 15000,

      // Instance variables (available in process.env)
      instance_var: "INSTANCE_ID",

      // Additional node arguments
      node_args: "--max-old-space-size=1024",

      // Post-update command (runs after deployment)
      post_update: ["npm install", 'echo "App updated"'],

      // Source map support
      source_map_support: true,

      // Disable auto restart if app crashes during startup
      disable_source_map_support: false,

      // Time zone
      // time: true,

      // Cron restart (restart at specific times)
      // cron_restart: '0 0 * * *', // Restart every day at midnight

      // Execute command before starting the app
      // pre_start: 'node scripts/pre-start.js'
    },
  ],

  /**
   * Deployment configuration
   *
   * Usage:
   *   pm2 deploy ecosystem.config.js production setup
   *   pm2 deploy ecosystem.config.js production
   */
  deploy: {
    // Production environment
    production: {
      // SSH user
      user: "deploy",

      // SSH host
      host: ["your-production-server.com"],

      // SSH port
      // port: 22,

      // Git branch
      ref: "origin/main",

      // Git repository
      repo: "git@github.com:username/api-caller-project.git",

      // Path on server
      path: "/var/www/api-caller-project",

      // SSH options
      ssh_options: "StrictHostKeyChecking=no",

      // Pre-deploy commands (run before deployment)
      "pre-deploy": "git fetch --all",

      // Post-deploy commands (run after deployment)
      "post-deploy": [
        "npm install",
        "pm2 reload ecosystem.config.js --env production",
        "pm2 save",
      ].join(" && "),

      // Environment variables for deployment
      env: {
        NODE_ENV: "production",
      },
    },

    // Staging environment
    staging: {
      user: "deploy",
      host: ["your-staging-server.com"],
      ref: "origin/develop",
      repo: "git@github.com:username/api-caller-project.git",
      path: "/var/www/api-caller-project-staging",
      ssh_options: "StrictHostKeyChecking=no",
      "post-deploy": [
        "npm install",
        "pm2 reload ecosystem.config.js --env staging",
        "pm2 save",
      ].join(" && "),
      env: {
        NODE_ENV: "staging",
      },
    },
  },
};
