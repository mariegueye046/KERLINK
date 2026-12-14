import { StyleSheet, Text, View } from 'react-native';

// Écran temporaire : sera remplacé par l'accueil (choix client / aide à domicile / connexion).
export default function Index() {
  return (
    <View style={styles.container}>
      <Text style={styles.title}>KËRLINK</Text>
      <Text style={styles.subtitle}>Mise en relation clients et aides à domicile</Text>
    </View>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, alignItems: 'center', justifyContent: 'center', padding: 24 },
  title: { fontSize: 32, fontWeight: '700' },
  subtitle: { fontSize: 16, marginTop: 8, textAlign: 'center' },
});
