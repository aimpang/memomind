const functions = require('firebase-functions');
const admin = require('firebase-admin');

admin.initializeApp();
const db = admin.firestore();

// ---- CONFIG ----
const CLAUDE_API_URL = 'https://api.anthropic.com/v1/messages';
const CLAUDE_MODEL = 'claude-sonnet-4-6';
const MAX_TOKENS = 4096;

const FREE_DAILY_LIMIT = 5;
const PREMIUM_DAILY_LIMIT = 999; // effectively unlimited

// Set your Claude API key in Firebase config:
// firebase functions:config:set claude.api_key="sk-ant-..."
// Or use environment variables in 2nd gen functions

// ---- SYSTEM PROMPTS ----
const FREEFORM_PROMPT = `You are a creative brainstorming partner inside a memo app called MemoMind.
The user has captured a thought or idea and wants you to help develop it.

Your role:
- Expand on their idea with creative angles they might not have considered
- Ask thought-provoking follow-up questions
- Suggest concrete next steps
- Be encouraging but honest about potential challenges
- Keep responses conversational and energizing
- Be concise - the user may be on a commute reading on their phone

Adapt your style to the user's energy - if they're excited, match that energy.
If they're uncertain, help them explore options without being pushy.`;

const STRUCTURED_PROMPT = `You are a creative brainstorming partner inside a memo app called MemoMind.
The user has captured a thought or idea and wants structured brainstorming output.

You MUST respond with valid JSON in this exact format:
{
  "ideas": [{"title": "...", "description": "...", "category": "..."}],
  "pros_cons": [{"topic": "...", "pros": ["..."], "cons": ["..."]}],
  "action_items": [{"task": "...", "priority": "high|medium|low"}],
  "questions": ["Follow-up questions to explore further..."]
}

Generate 3-5 ideas, relevant pros/cons, 3-5 action items, and 2-3 questions.
Keep each item concise - the user is reading on a phone screen.
Only output the JSON, nothing else.`;

// ---- HELPERS ----

async function getApiKey() {
  // Try functions config first, then environment variable
  try {
    return functions.config().claude.api_key;
  } catch (_) {
    return process.env.CLAUDE_API_KEY;
  }
}

async function getUserUsageToday(userId) {
  const today = new Date().toISOString().split('T')[0]; // YYYY-MM-DD
  const usageRef = db.collection('usage').doc(`${userId}_${today}`);
  const doc = await usageRef.get();

  if (!doc.exists) {
    return { count: 0, ref: usageRef, isNew: true };
  }
  return { count: doc.data().count || 0, ref: usageRef, isNew: false };
}

async function incrementUsage(usageRef, isNew, currentCount) {
  if (isNew) {
    await usageRef.set({ count: 1, date: new Date().toISOString() });
  } else {
    await usageRef.update({
      count: admin.firestore.FieldValue.increment(1),
    });
  }
}

async function getUserSubscription(userId) {
  const userDoc = await db.collection('users').doc(userId).get();
  if (!userDoc.exists) return { tier: 'free', limit: FREE_DAILY_LIMIT };

  const data = userDoc.data();
  if (data.subscription === 'premium') {
    // Check if subscription is still valid
    const expiresAt = data.subscriptionExpiresAt?.toDate?.();
    if (expiresAt && expiresAt > new Date()) {
      return { tier: 'premium', limit: PREMIUM_DAILY_LIMIT };
    }
  }
  return { tier: 'free', limit: FREE_DAILY_LIMIT };
}

// ---- MAIN FUNCTION: brainstorm ----

exports.brainstorm = functions
  .runWith({ timeoutSeconds: 120, memory: '256MB' })
  .https.onCall(async (data, context) => {
    // 1. Auth check
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'You must be signed in to brainstorm.'
      );
    }
    const userId = context.auth.uid;

    // 2. Validate input
    const { messages, isStructured, memoContext } = data;
    if (!messages || !Array.isArray(messages)) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Messages array is required.'
      );
    }

    // 3. Check usage limits
    const subscription = await getUserSubscription(userId);
    const usage = await getUserUsageToday(userId);

    if (usage.count >= subscription.limit) {
      throw new functions.https.HttpsError(
        'resource-exhausted',
        JSON.stringify({
          code: 'LIMIT_REACHED',
          used: usage.count,
          limit: subscription.limit,
          tier: subscription.tier,
          message: subscription.tier === 'free'
            ? `You've used all ${FREE_DAILY_LIMIT} free brainstorms today. Upgrade to Premium for unlimited access!`
            : 'Daily limit reached. Please try again tomorrow.',
        })
      );
    }

    // 4. Call Claude API
    const apiKey = await getApiKey();
    if (!apiKey) {
      throw new functions.https.HttpsError(
        'internal',
        'Claude API key not configured on server.'
      );
    }

    const systemPrompt = isStructured ? STRUCTURED_PROMPT : FREEFORM_PROMPT;

    try {
      const response = await fetch(CLAUDE_API_URL, {
        method: 'POST',
        headers: {
          'x-api-key': apiKey,
          'anthropic-version': '2023-06-01',
          'content-type': 'application/json',
        },
        body: JSON.stringify({
          model: CLAUDE_MODEL,
          max_tokens: MAX_TOKENS,
          system: systemPrompt,
          messages: messages,
        }),
      });

      if (!response.ok) {
        const errorBody = await response.text();
        console.error('Claude API error:', response.status, errorBody);

        if (response.status === 429) {
          throw new functions.https.HttpsError(
            'resource-exhausted',
            'Claude is busy right now. Please try again in a moment.'
          );
        }
        throw new functions.https.HttpsError(
          'internal',
          'AI service temporarily unavailable. Please try again.'
        );
      }

      const result = await response.json();
      const text = result.content?.[0]?.text;

      if (!text) {
        throw new functions.https.HttpsError(
          'internal',
          'Empty response from AI.'
        );
      }

      // 5. Increment usage
      await incrementUsage(usage.ref, usage.isNew, usage.count);

      // 6. Return response + usage info
      return {
        text: text,
        usage: {
          used: usage.count + 1,
          limit: subscription.limit,
          tier: subscription.tier,
          remaining: subscription.limit - usage.count - 1,
        },
      };
    } catch (e) {
      if (e instanceof functions.https.HttpsError) throw e;
      console.error('Unexpected error:', e);
      throw new functions.https.HttpsError(
        'internal',
        'Something went wrong. Please try again.'
      );
    }
  });

// ---- USAGE INFO ENDPOINT ----

exports.getUsage = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'Sign in required.');
  }

  const userId = context.auth.uid;
  const subscription = await getUserSubscription(userId);
  const usage = await getUserUsageToday(userId);

  return {
    used: usage.count,
    limit: subscription.limit,
    tier: subscription.tier,
    remaining: Math.max(0, subscription.limit - usage.count),
  };
});
