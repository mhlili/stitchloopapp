import { View, Text, Pressable, StyleSheet } from 'react-native';
import { router } from 'expo-router';
import { clearToken } from '../../lib/api';

// Placeholder: build this screen the same way as market.jsx
export default function Account() {
  async function logOut() {
  await clearToken();
  router.replace('/login');
}

  return (
    <View style={{ flex: 1, alignItems: 'center', justifyContent: 'center' }}>
      <Text>Account</Text>
      <Pressable style={styles.button} onPress={logOut}>
        <Text style={styles.buttonText}>Log out</Text>
      </Pressable>
    </View>
  );
}

const styles = StyleSheet.create({
  button: { backgroundColor: '#3b2335', paddingVertical: 14, paddingHorizontal: 32, borderRadius: 4, marginTop: 24 },
  buttonText: { color: '#fff', fontWeight: '600' },
});
