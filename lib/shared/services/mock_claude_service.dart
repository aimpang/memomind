import 'dart:async';
import 'dart:convert';

class MockClaudeService {
  /// Simulates a Claude freeform response with streaming
  Stream<String> streamFreeformResponse(String memoContent) async* {
    final response = _generateFreeformResponse(memoContent);
    // Simulate streaming by yielding word by word
    final words = response.split(' ');
    for (int i = 0; i < words.length; i++) {
      await Future.delayed(const Duration(milliseconds: 40));
      yield i == 0 ? words[i] : ' ${words[i]}';
    }
  }

  /// Simulates a Claude structured response
  Stream<String> streamStructuredResponse(String memoContent) async* {
    final response = _generateStructuredResponse();
    // Yield the full JSON at once (structured needs valid JSON)
    await Future.delayed(const Duration(milliseconds: 800));
    yield response;
  }

  String _generateFreeformResponse(String content) {
    return '''This is a really interesting idea! Let me expand on a few angles:

**Building on your concept:**
The core insight here is strong. What makes this compelling is that it solves a real problem people face daily. I'd suggest thinking about the *minimum viable version* - what's the simplest form that still delivers value?

**Some creative directions to explore:**
- What if you added a social/community element? Others might have similar ideas and you could collaborate
- Consider the "10x version" - if this worked perfectly, what would it enable that's currently impossible?
- Think about who would be the *first* 100 users and what specifically would make them tell a friend

**Potential challenges to consider:**
The main risk I see is scope creep - this could easily become too ambitious. I'd recommend picking the ONE feature that matters most and nailing it before expanding.

**Questions to push your thinking:**
1. What's the single metric you'd use to know if this is working?
2. Is there an existing tool that does 80% of this? If so, what's the critical 20% gap?
3. What would make you personally use this every day?

Want me to dive deeper into any of these angles? I could also help you map out a concrete MVP plan or explore the competitive landscape.''';
  }

  String _generateStructuredResponse() {
    final response = {
      'ideas': [
        {
          'title': 'Start with a focused MVP',
          'description':
              'Build the core feature first without any extras. Get 10 users to test it and iterate based on their feedback before adding complexity.',
          'category': 'Strategy',
        },
        {
          'title': 'Community-driven approach',
          'description':
              'Add a lightweight sharing mechanism where users can exchange ideas or builds. This creates a network effect.',
          'category': 'Growth',
        },
        {
          'title': 'AI-powered personalization',
          'description':
              'Use AI to learn user preferences over time and surface increasingly relevant suggestions. This becomes a moat.',
          'category': 'Product',
        },
        {
          'title': 'Offline-first architecture',
          'description':
              'Design for unreliable connectivity from day one. Users on commutes need the app to work without internet.',
          'category': 'Technical',
        },
      ],
      'pros_cons': [
        {
          'topic': 'Building this as a mobile app',
          'pros': [
            'Always with the user - capture ideas instantly',
            'Voice input natural on mobile',
            'Push notifications for follow-ups',
            'Camera/sensor integrations possible',
          ],
          'cons': [
            'App store review process slows releases',
            'Need to support multiple screen sizes',
            'Battery/performance constraints',
          ],
        },
      ],
      'action_items': [
        {'task': 'Define your target user persona in one sentence', 'priority': 'high'},
        {
          'task': 'List 3 competing products and identify their biggest gap',
          'priority': 'high'
        },
        {
          'task': 'Sketch out 5 key screens on paper before coding',
          'priority': 'medium'
        },
        {
          'task': 'Set up analytics to track the one metric that matters',
          'priority': 'medium'
        },
        {
          'task': 'Find 5 potential beta testers and get their commitment',
          'priority': 'low'
        },
      ],
      'questions': [
        'What would make someone open this app every day vs. once a week?',
        'If you could only keep ONE feature, which would it be and why?',
        'Who is your "anti-user" - the person this is explicitly NOT for?',
      ],
    };
    return jsonEncode(response);
  }
}
