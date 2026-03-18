const PORT = 3001;
const HOST = `http://localhost:${PORT}`;

async function request(method, path, body = null, token = null) {
  const headers = { 'Content-Type': 'application/json' };
  if (token) headers['Authorization'] = `Bearer ${token}`;

  const options = { method, headers };
  if (body) options.body = JSON.stringify(body);

  const res = await fetch(`${HOST}${path}`, options);
  let data;
  try {
    const text = await res.text();
    try {
      data = JSON.parse(text);
    } catch {
      data = text;
    }
  } catch (e) {
    data = null;
  }
  return { status: res.status, data };
}

async function runTests() {
  console.log("\n=== NeuroCry QA API Integration Tests ===");
  try {
    let token = '';
    const email = `testqa_${Date.now()}@neurocry.com`;

    // 1. Register User
    console.log(`\n[TEST] POST /api/auth/register`);
    let res = await request('POST', '/api/auth/register', {
      name: 'QA Tester', email: email, password: 'password123'
    });
    if (res.status !== 201) throw new Error(`Expected 201, got ${res.status}. Data: ${JSON.stringify(res.data)}`);
    console.log("✅ Registration passed.");

    // 2. Login User
    console.log(`\n[TEST] POST /api/auth/login`);
    res = await request('POST', '/api/auth/login', {
      email: email, password: 'password123'
    });
    if (res.status !== 200 || !res.data.success) throw new Error(`Expected 200, got ${res.status}. Data: ${JSON.stringify(res.data)}`);
    token = res.data.token;
    console.log("✅ Login passed.");

    // 3. Create Patient
    console.log(`\n[TEST] POST /api/patients`);
    res = await request('POST', '/api/patients', {
      name: 'Baby QA', gender: 'Female', age_weeks: 4, weight: 5, parent_name: 'QA Tester'
    }, token);
    if (res.status !== 201) throw new Error(`Expected 201, got ${res.status}. Data: ${JSON.stringify(res.data)}`);
    const patientId = res.data.id;
    console.log("✅ Patient Creation passed.");

    // 4. Analyze Audio (Stub)
    console.log(`\n[TEST] POST /api/analyze/audio`);
    res = await request('POST', '/api/analyze/audio', {
      patient_id: patientId, audio_data: 'base64audio='
    }, token);
    if (res.status !== 200 || !res.data.cry_type) throw new Error(`Expected 200, got ${res.status}. Data: ${JSON.stringify(res.data)}`);
    console.log("✅ Audio Analysis (Mock) passed.");

    // 5. Dashboard
    console.log(`\n[TEST] GET /api/dashboard`);
    res = await request('GET', '/api/dashboard', null, token);
    if (res.status !== 200 || res.data.total_patients < 1) throw new Error(`Expected 200, got ${res.status}. Data: ${JSON.stringify(res.data)}`);
    console.log("✅ Dashboard load passed.");

    // 6. Historyz
    console.log(`\n[TEST] GET /api/history`);
    res = await request('GET', '/api/history', null, token);
    if (res.status !== 200 || !Array.isArray(res.data.history) || res.data.history.length < 1) {
      throw new Error(`Expected 200, got ${res.status}. Data: ${JSON.stringify(res.data)}`);
    }
    console.log("✅ History load passed.");

    console.log("\n🚀 ALL QA API TESTS PASSED SUCCESSFULLY!");

  } catch (error) {
    console.error("❌ TEST FAILED:", error.message);
    process.exit(1);
  }
}

runTests();
