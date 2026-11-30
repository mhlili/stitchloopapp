import { View, Text, StyleSheet } from 'react-native';
import AppHeader from '../components/AppHeader';

// Placeholder: data comes from GET /items/bottom-of-closet
export default function Warnings() {
  return (
    <View style={styles.screen}>
      <AppHeader showBack />
      <View style={styles.body}>
        <Text style={styles.title}>Bottom of the Closet</Text>
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1, backgroundColor: '#f4f4f4' },
  body: { flex: 1, alignItems: 'center', paddingTop: 24 },
  title: { fontSize: 18, fontWeight: '700' },
});
