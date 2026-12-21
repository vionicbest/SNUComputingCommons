// pm2 설정: `npx pm2 start ecosystem.config.cjs`
// .env 를 읽으므로 Node.js 20.6 이상이 필요합니다.
module.exports = {
  apps: [
    {
      name: 'computingcommons',
      script: './build/index.js',
      node_args: '--env-file=.env',
      instances: 1,
      autorestart: true,
      watch: false,
      max_memory_restart: '300M',
    },
  ],
};
