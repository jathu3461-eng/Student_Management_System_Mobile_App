const { createApp } = require('./server');

const PORT = Number(process.env.PORT) || 3001;
const { app } = createApp();

app.listen(PORT, '0.0.0.0', () => {
  console.log(`Academic Student Companion Mock API running on http://localhost:${PORT}`);
  console.log('Fixture accounts:');
  console.log('  - Jathusagini : it24100076@gmail.com / 200377800095');
  console.log('  - Thanusagini : it24100077@gmail.com / 200377800096');
  console.log('Debug controls:');
  console.log('  - GET  /debug/state');
  console.log('  - POST /debug/expire-token');
  console.log('  - POST /debug/mode   {"mode":"normal|force_401|timeout|slow","delayMs":12000}');
  console.log('  - POST /debug/reset');
});
