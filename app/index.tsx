import { useState } from "react";
import { SafeAreaView, ScrollView, View, Text, TextInput, Pressable, StyleSheet } from "react-native";

const tracks = [
  { title: "Midnight City", artist: "M83", tag: "Electronic" },
  { title: "Snooze", artist: "SZA", tag: "R&B" },
  { title: "Blinding Lights", artist: "The Weeknd", tag: "Pop" },
  { title: "Location", artist: "Dave", tag: "Rap" }
];

export default function Home() {
  const [tab, setTab] = useState("Home");
  const [query, setQuery] = useState("");
  const [playing, setPlaying] = useState("");
  const visible = tracks.filter(t => (t.title + t.artist).toLowerCase().includes(query.toLowerCase()));

  return <SafeAreaView style={s.safe}>
    <View style={s.header}>
      <View><Text style={s.brand}>riffly<span> </span>♫</Text><Text style={s.tagline}>YOUR SOUND. YOUR WORLD.</Text></View>
      <Text style={s.avatar}>J</Text>
    </View>
    <ScrollView contentContainerStyle={s.content}>
      <Text style={s.eyebrow}>MADE FOR YOUR MOMENT</Text>
      <Text style={s.heading}>{tab === "Home" ? "Find your
next favourite." : tab}</Text>
      <TextInput value={query} onChangeText={setQuery} placeholder="Search tracks and artists" placeholderTextColor="#858b99" style={s.search}/>
      <View style={s.sectionRow}><Text style={s.section}>Popular right now</Text><Text style={s.muted}>SEE ALL</Text></View>
      {visible.map((t, i) => <Pressable key={t.title} onPress={() => setPlaying(t.title)} style={s.track}>
        <View style={[s.art, {backgroundColor: ["#3c5a8e","#8b496a","#b56d37","#3c786b"][i%4]}]}><Text style={s.artText}>♫</Text></View>
        <View style={s.trackInfo}><Text style={s.trackTitle}>{t.title}</Text><Text style={s.artist}>{t.artist} · {t.tag}</Text></View>
        <Text style={s.play}>{playing === t.title ? "Ⅱ" : "▶"}</Text>
      </Pressable>)}
      <View style={s.note}><Text style={s.noteTitle}>Your library, your way.</Text><Text style={s.muted}>Save favourites and build playlists as Riffly grows.</Text></View>
    </ScrollView>
    {playing ? <View style={s.player}><View><Text style={s.trackTitle}>{playing}</Text><Text style={s.artist}>Preview interface · no audio source connected</Text></View><Pressable onPress={() => setPlaying("")}><Text style={s.play}>Ⅱ</Text></Pressable></View> : null}
    <View style={s.nav}>{["Home","Search","Library","Account"].map(x=><Pressable key={x} onPress={()=>{setTab(x);if(x!=="Search")setQuery("");}}><Text style={[s.navText,tab===x&&s.active]}>{x}</Text></Pressable>)}</View>
  </SafeAreaView>;
}
const s = StyleSheet.create({
 safe:{flex:1,backgroundColor:"#090b10"},header:{paddingHorizontal:22,paddingTop:14,paddingBottom:12,flexDirection:"row",justifyContent:"space-between",alignItems:"center"},
 brand:{fontSize:29,fontWeight:"900",color:"#fff",letterSpacing:-1},tagline:{fontSize:9,color:"#a6adbb",letterSpacing:2,marginTop:1},
 avatar:{width:36,height:36,borderRadius:18,backgroundColor:"#315ce8",color:"#fff",textAlign:"center",textAlignVertical:"center",fontWeight:"800",overflow:"hidden",paddingTop:8},
 content:{paddingHorizontal:22,paddingTop:22,paddingBottom:100},eyebrow:{color:"#6e91ff",fontSize:10,fontWeight:"800",letterSpacing:2},
 heading:{fontSize:39,lineHeight:44,color:"#fff",fontWeight:"900",marginTop:10,marginBottom:22},
 search:{backgroundColor:"#171b25",borderRadius:13,padding:15,color:"#fff",fontSize:15,marginBottom:30},
 sectionRow:{flexDirection:"row",justifyContent:"space-between",alignItems:"center",marginBottom:14},
 section:{fontSize:21,color:"#fff",fontWeight:"800"},muted:{fontSize:11,color:"#8991a1"},
 track:{flexDirection:"row",alignItems:"center",paddingVertical:9,gap:13},
 art:{width:54,height:54,borderRadius:9,alignItems:"center",justifyContent:"center"},
 artText:{fontSize:28,color:"#fff"},trackInfo:{flex:1},trackTitle:{color:"#fff",fontSize:15,fontWeight:"700"},artist:{color:"#9299a8",fontSize:12,marginTop:4},
 play:{color:"#fff",fontSize:17,padding:9},note:{backgroundColor:"#151a26",padding:18,borderRadius:15,marginTop:25},
 noteTitle:{color:"#fff",fontSize:17,fontWeight:"800",marginBottom:7},player:{position:"absolute",bottom:65,left:12,right:12,backgroundColor:"#20283a",borderRadius:12,padding:12,flexDirection:"row",justifyContent:"space-between",alignItems:"center"},
 nav:{position:"absolute",bottom:0,left:0,right:0,backgroundColor:"#11151e",paddingVertical:17,paddingHorizontal:18,flexDirection:"row",justifyContent:"space-around"},
 navText:{color:"#858c9a",fontSize:12,fontWeight:"700"},active:{color:"#6d91ff"}
});
