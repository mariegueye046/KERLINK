import { createApp } from './app.js';
import { config } from './config.js';

createApp().listen(config.PORT, () => {
  console.log(`API KËRLINK démarrée sur le port ${config.PORT} (${config.NODE_ENV})`);
});
