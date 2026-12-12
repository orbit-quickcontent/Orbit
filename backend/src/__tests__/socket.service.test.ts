jest.mock('../services/redis.service', () => ({
  redis: null,
  REDIS_KEYS: {
    bookingDispatch: (id: string) => `dispatch:${id}`,
  },
}));

jest.mock('../services/firebase-admin', () => ({
  firestore: {
    collection: () => ({
      add: jest.fn().mockResolvedValue(undefined),
    }),
  },
}));

import {
  emitToBooking,
  emitToPartner,
  pollChannelEvents,
  SOCKET_EVENTS,
} from '../services/socket.service';

describe('Realtime polling event bus', () => {
  it('records and filters booking and partner channel events', async () => {
    const bookingId = 'bk_test_1';
    const partnerId = 'pt_test_1';

    emitToBooking(bookingId, SOCKET_EVENTS.BOOKING_STATUS_UPDATE, {
      status: 'CONFIRMED',
    });
    emitToPartner(partnerId, SOCKET_EVENTS.DISPATCH_NEW, {
      bookingId,
      address: 'Connaught Place, New Delhi',
    });

    const bookingPoll = await pollChannelEvents(`booking:${bookingId}`);
    expect(bookingPoll.events).toHaveLength(1);
    expect(bookingPoll.events[0].event).toBe(SOCKET_EVENTS.BOOKING_STATUS_UPDATE);
    expect(bookingPoll.events[0].payload.status).toBe('CONFIRMED');

    const partnerPoll = await pollChannelEvents(`partner:${partnerId}`);
    expect(partnerPoll.events).toHaveLength(1);
    expect(partnerPoll.events[0].event).toBe(SOCKET_EVENTS.DISPATCH_NEW);
    expect(partnerPoll.events[0].payload.bookingId).toBe(bookingId);

    const sincePoll = await pollChannelEvents(
      `booking:${bookingId}`,
      bookingPoll.serverTime
    );
    expect(sincePoll.events).toHaveLength(0);
  });
});
