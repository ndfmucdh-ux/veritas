import { createClientFromRequest } from 'npm:@base44/sdk@0.8.25';

Deno.serve(async (req) => {
  try {
    const base44 = createClientFromRequest(req);
    const user = await base44.auth.me();
    if (!user) {
      return Response.json({ error: 'Unauthorized' }, { status: 401 });
    }

    const body = await req.json().catch(() => null);
    const { planTitle, planDays, calendarType, connectorId } = body || {};

    if (!planTitle || !Array.isArray(planDays) || planDays.length === 0 || !calendarType || !connectorId) {
      return Response.json({ error: 'Missing required fields' }, { status: 400 });
    }
    if (calendarType !== 'google') {
      return Response.json({ error: 'Only Google Calendar sync is supported from backend; use native iOS Calendar export on Apple devices.' }, { status: 400 });
    }
    const cappedDays = planDays.slice(0, 90);

    // Get the user's calendar connection
    const connection = await base44.asServiceRole.connectors.getCurrentAppUserConnection(connectorId);
    if (!connection?.accessToken) {
      return Response.json({ error: 'Calendar not connected' }, { status: 401 });
    }

    const events = [];
    const startDate = new Date();

    for (let i = 0; i < cappedDays.length; i++) {
      const day = cappedDays[i] || {};
      const eventDate = new Date(startDate);
      eventDate.setDate(eventDate.getDate() + i);

      const event = {
        summary: `${String(planTitle).slice(0, 100)} - Day ${i + 1}: ${String(day.description || '').slice(0, 120)}`,
        description: `Reading plan: ${String(day.description || '')}\nBooks: ${Array.isArray(day.books) ? day.books.join(', ') : 'N/A'}`,
        start: {
          date: eventDate.toISOString().split('T')[0],
        },
        end: {
          date: new Date(eventDate.getTime() + 86400000).toISOString().split('T')[0],
        },
      };

      const res = await fetch(
        'https://www.googleapis.com/calendar/v3/calendars/primary/events',
        {
          method: 'POST',
          headers: {
            'Authorization': `Bearer ${connection.accessToken}`,
            'Content-Type': 'application/json',
          },
          body: JSON.stringify(event),
          signal: AbortSignal.timeout(10000),
        }
      );

      if (res.ok) {
        const created = await res.json();
        events.push(created.id);
      }
    }

    // Save sync metadata to user preferences
    const syncedPlans = user.synced_calendar_plans || [];
    syncedPlans.push({
      planTitle,
      calendarType,
      eventIds: events,
      syncedAt: new Date().toISOString(),
    });

    await base44.auth.updateMe({
      synced_calendar_plans: syncedPlans,
    });

    return Response.json({
      success: true,
      planTitle,
      eventsCreated: events.length,
      calendarType,
    });
  } catch (error) {
    return Response.json({ error: error.message }, { status: 500 });
  }
});