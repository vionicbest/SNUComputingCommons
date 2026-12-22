// pm2 설정: `npx pm2 start ecosystem.config.cjs`
// .env 를 읽으므로 Node.js 20.6 이상이 필요합니다.
const path = require('node:path');

module.exports = {
  apps: [
    {
      name: 'computingcommons',
      script: './build/index.js',
      // 부팅 시 pm2는 다른 폴더에서 시작되므로 경로를 모두 이 폴더 기준으로 고정한다.
      cwd: __dirname,
      exec_mode: 'fork',
      node_args: `--env-file=${path.join(__dirname, '.env')}`,
      watch: false,
      autorestart: true,
      max_memory_restart: '300M'
    }
  ]
};
