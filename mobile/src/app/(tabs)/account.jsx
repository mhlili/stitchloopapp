import { useCallback, useState } from 'react';
import {
  View, Text, TextInput, ScrollView, Pressable, StyleSheet, Alert, RefreshControl,
} from 'react-native';
import { router, useFocusEffect } from 'expo-router';
import { api, clearToken } from '../../lib/api';

const PLUM = '#3b2335';

const TABS = [
  { key: 'profile', label: 'Profile' },
  { key: 'settings', label: 'Settings' },
  { key: 'activity', label: 'Activity' },
];

export default function Account() {
  const [tab, setTab] = useState('profile');
  const [loading, setLoading] = useState(false);
  const [saving, setSaving] = useState(false);

  // Profile state (GET/PATCH /users/me)
  const [user, setUser] = useState(null);
  const [username, setUsername] = useState('');
  const [photoUrl, setPhotoUrl] = useState('');

  // Settings state (GET/PATCH /users/me/settings)
  const [address1, setAddress1] = useState('');
  const [address2, setAddress2] = useState('');
  const [city, setCity] = useState('');
  const [stateCode, setStateCode] = useState('');
  const [postalCode, setPostalCode] = useState('');
  const [country, setCountry] = useState('US');
  const [reminderDays, setReminderDays] = useState('60');

  // Activity state (followers, following, notifications)
  const [followers, setFollowers] = useState([]);
  const [following, setFollowing] = useState([]);
  const [notifications, setNotifications] = useState([]);

  const load = useCallback(async () => {
    setLoading(true);
    try {
      const [me, settings, flwrs, flwng, notifs] = await Promise.all([
        api('/users/me'),
        api('/users/me/settings'),
        api('/users/me/followers'),
        api('/users/me/following'),
        api('/users/me/notifications'),
      ]);

      setUser(me);
      setUsername(me.username || '');
      setPhotoUrl(me.profile_photo_url || '');

      setAddress1(settings.address_line1 || '');
      setAddress2(settings.address_line2 || '');
      setCity(settings.city || '');
      setStateCode(settings.state || '');
      setPostalCode(settings.postal_code || '');
      setCountry(settings.country || 'US');
      setReminderDays(String(settings.reminder_after_days ?? 60));

      setFollowers(flwrs);
      setFollowing(flwng);
      setNotifications(notifs);
    } catch (err) {
      Alert.alert('Could not load account', err.message);
    } finally {
      setLoading(false);
    }
  }, []);

  useFocusEffect(useCallback(() => { load(); }, [load]));

  async function saveProfile() {
    setSaving(true);
    try {
      const updated = await api('/users/me', {
        method: 'PATCH',
        body: {
          username: username.trim(),
          profile_photo_url: photoUrl.trim() || null,
        },
      });
      setUser(updated);
      Alert.alert('Saved', 'Profile updated.');
    } catch (err) {
      Alert.alert('Update failed', err.message);
    } finally {
      setSaving(false);
    }
  }

  async function saveSettings() {
    const days = Number(reminderDays);
    if (!Number.isInteger(days) || days <= 0) {
      Alert.alert('Invalid value', 'Reminder days must be a positive number.');
      return;
    }

    setSaving(true);
    try {
      await api('/users/me/settings', {
        method: 'PATCH',
        body: {
          address_line1: address1.trim() || null,
          address_line2: address2.trim() || null,
          city: city.trim() || null,
          state: stateCode.trim() || null,
          postal_code: postalCode.trim() || null,
          country: country.trim() || 'US',
          reminder_after_days: days,
        },
      });
      Alert.alert('Saved', 'Shipping and closet reminder settings updated.');
    } catch (err) {
      Alert.alert('Update failed', err.message);
    } finally {
      setSaving(false);
    }
  }

  async function markAllRead() {
    try {
      await api('/users/me/notifications/read', { method: 'PATCH' });
      setNotifications((prev) => prev.map((n) => ({ ...n, is_read: 1 })));
    } catch (err) {
      Alert.alert('Error', err.message);
    }
  }

  async function logOut() {
    await clearToken();
    router.replace('/login');
  }

  const unreadCount = notifications.filter((n) => !n.is_read).length;

  return (
    <View style={styles.screen}>
      {/* Plum top sub-navigation matching market.jsx */}
      <View style={styles.tabBar}>
        {TABS.map((t) => (
          <Pressable key={t.key} onPress={() => setTab(t.key)} style={styles.tab}>
            <Text style={[styles.tabText, tab === t.key && styles.tabTextActive]}>
              {t.label}
              {t.key === 'activity' && unreadCount > 0 ? ` (${unreadCount})` : ''}
            </Text>
          </Pressable>
        ))}
      </View>

      <ScrollView
        contentContainerStyle={styles.content}
        refreshControl={<RefreshControl refreshing={loading} onRefresh={load} />}
      >
        {tab === 'profile' && (
          <>
            <View style={styles.card}>
              <Text style={styles.handle}>@{user?.username || 'loading'}</Text>
              <Text style={styles.meta}>{user?.email}</Text>

              <View style={styles.countRow}>
                <Pressable style={styles.countBox} onPress={() => setTab('activity')}>
                  <Text style={styles.countNum}>{followers.length}</Text>
                  <Text style={styles.meta}>Followers</Text>
                </Pressable>
                <Pressable style={styles.countBox} onPress={() => setTab('activity')}>
                  <Text style={styles.countNum}>{following.length}</Text>
                  <Text style={styles.meta}>Following</Text>
                </Pressable>
              </View>
            </View>

            <View style={styles.card}>
              <Text style={styles.sectionTitle}>Edit Profile</Text>

              <Text style={styles.label}>Username</Text>
              <TextInput
                style={styles.input}
                value={username}
                onChangeText={setUsername}
                autoCapitalize="none"
                placeholder="username"
              />

              <Text style={styles.label}>Profile Photo URL</Text>
              <TextInput
                style={styles.input}
                value={photoUrl}
                onChangeText={setPhotoUrl}
                autoCapitalize="none"
                placeholder="https://..."
              />

              <Pressable style={styles.button} onPress={saveProfile} disabled={saving}>
                <Text style={styles.buttonText}>{saving ? 'Saving...' : 'Save Profile'}</Text>
              </Pressable>
            </View>

            <Pressable style={styles.logoutButton} onPress={logOut}>
              <Text style={styles.logoutText}>Log out</Text>
            </Pressable>
          </>
        )}

        {tab === 'settings' && (
          <View style={styles.card}>
            <Text style={styles.sectionTitle}>Closet Reminder</Text>
            <Text style={styles.label}>Bottom-of-closet warning after (days)</Text>
            <TextInput
              style={styles.input}
              value={reminderDays}
              onChangeText={setReminderDays}
              keyboardType="number-pad"
              placeholder="60"
            />

            <Text style={[styles.sectionTitle, { marginTop: 18 }]}>Shipping Address</Text>

            <Text style={styles.label}>Address Line 1</Text>
            <TextInput style={styles.input} value={address1} onChangeText={setAddress1} placeholder="123 Main St" />

            <Text style={styles.label}>Address Line 2</Text>
            <TextInput style={styles.input} value={address2} onChangeText={setAddress2} placeholder="Apt 4B" />

            <Text style={styles.label}>City</Text>
            <TextInput style={styles.input} value={city} onChangeText={setCity} placeholder="Boston" />

            <View style={styles.row}>
              <View style={{ flex: 1, marginRight: 8 }}>
                <Text style={styles.label}>State</Text>
                <TextInput style={styles.input} value={stateCode} onChangeText={setStateCode} placeholder="MA" />
              </View>
              <View style={{ flex: 1 }}>
                <Text style={styles.label}>Postal Code</Text>
                <TextInput style={styles.input} value={postalCode} onChangeText={setPostalCode} placeholder="02115" />
              </View>
            </View>

            <Text style={styles.label}>Country</Text>
            <TextInput style={styles.input} value={country} onChangeText={setCountry} placeholder="US" />

            <Pressable style={styles.button} onPress={saveSettings} disabled={saving}>
              <Text style={styles.buttonText}>{saving ? 'Saving...' : 'Save Settings'}</Text>
            </Pressable>
          </View>
        )}

        {tab === 'activity' && (
          <>
            <View style={styles.card}>
              <View style={styles.rowBetween}>
                <Text style={styles.sectionTitle}>Notifications</Text>
                {unreadCount > 0 && (
                  <Pressable onPress={markAllRead}>
                    <Text style={styles.link}>Mark all read</Text>
                  </Pressable>
                )}
              </View>

              {notifications.length === 0 ? (
                <Text style={styles.meta}>No notifications yet.</Text>
              ) : (
                notifications.map((n) => (
                  <View
                    key={n.notification_id}
                    style={[styles.listRow, !n.is_read && styles.unreadRow]}
                  >
                    <Text style={styles.notifText}>{n.message}</Text>
                    <Text style={styles.badge}>{n.notification_type}</Text>
                  </View>
                ))
              )}
            </View>

            <View style={styles.card}>
              <Text style={styles.sectionTitle}>Followers ({followers.length})</Text>
              {followers.length === 0
                ? <Text style={styles.meta}>No followers yet.</Text>
                : followers.map((f) => (
                    <Text key={f.user_id} style={styles.listRow}>@{f.username}</Text>
                  ))}
            </View>

            <View style={styles.card}>
              <Text style={styles.sectionTitle}>Following ({following.length})</Text>
              {following.length === 0
                ? <Text style={styles.meta}>Not following anyone yet.</Text>
                : following.map((f) => (
                    <Text key={f.user_id} style={styles.listRow}>@{f.username}</Text>
                  ))}
            </View>
          </>
        )}
      </ScrollView>
    </View>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1, backgroundColor: '#f4f4f4' },
  tabBar: {
    flexDirection: 'row',
    justifyContent: 'space-around',
    backgroundColor: PLUM,
    paddingVertical: 12,
  },
  tab: { paddingHorizontal: 8 },
  tabText: { color: '#c9b8c4', fontSize: 18, fontWeight: '700' },
  tabTextActive: { color: '#fff' },
  content: { padding: 14, paddingBottom: 36 },
  card: { backgroundColor: '#fff', padding: 16, marginBottom: 14 },
  handle: { fontSize: 20, fontWeight: '700', color: PLUM },
  sectionTitle: { fontSize: 16, fontWeight: '700', color: PLUM, marginBottom: 8 },
  meta: { color: '#555', marginTop: 2 },
  countRow: { flexDirection: 'row', marginTop: 14, gap: 24 },
  countBox: { alignItems: 'flex-start' },
  countNum: { fontSize: 18, fontWeight: '700', color: '#222' },
  label: { fontSize: 13, fontWeight: '600', color: '#444', marginTop: 10, marginBottom: 4 },
  input: {
    borderWidth: 1,
    borderColor: '#ddd',
    borderRadius: 4,
    paddingHorizontal: 10,
    paddingVertical: 9,
    backgroundColor: '#fafafa',
  },
  row: { flexDirection: 'row' },
  rowBetween: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' },
  button: {
    backgroundColor: PLUM,
    paddingVertical: 12,
    borderRadius: 4,
    alignItems: 'center',
    marginTop: 16,
  },
  buttonText: { color: '#fff', fontWeight: '600' },
  logoutButton: {
    borderWidth: 1,
    borderColor: PLUM,
    paddingVertical: 12,
    borderRadius: 4,
    alignItems: 'center',
    backgroundColor: '#fff',
  },
  logoutText: { color: PLUM, fontWeight: '600' },
  link: { color: PLUM, fontWeight: '600', fontSize: 13 },
  listRow: {
    paddingVertical: 8,
    borderTopWidth: 1,
    borderTopColor: '#eee',
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
  },
  unreadRow: { backgroundColor: '#faf5f8', paddingHorizontal: 6 },
  notifText: { flex: 1, color: '#222', marginRight: 8 },
  badge: { fontSize: 11, color: PLUM, fontWeight: '700', textTransform: 'uppercase' },
});