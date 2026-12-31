import 'package:flutter/material.dart';
import 'ai.dart';
import 'data.dart';
import 'screens.dart';

// Category, then each topic with two verse positions.
const bibleTopics = {
  "The Sovereignty of God": [
    ["The Absolute Sovereignty of God", "18.114.2", "26.3.34"],
    ["God Rules Over All Things", "18.102.18", "8.1.5"],
    ["The Unchangeable Purpose of God", "57.5.16", "38.2.5"],
    ["God's Eternal Decree", "22.45.9", "22.13.23"],
    ["The Power and Authority of God", "18.61.10", "39.27.17"],
    ["God Works All Things After His Own Will", "48.0.10", "18.134.5"],
    ["Nothing Is Too Hard for the Lord", "0.17.13", "23.31.16"],
    ["The Providence of God", "44.7.27", "19.15.32"],
    ["God's Control Over Nations and Kingdoms", "26.1.20", "43.16.25"],
    ["The Glory of God's Sovereign Will", "44.10.35", "65.3.10"],
  ],
  "Election and Predestination": [
    ["God's Eternal Election", "51.0.3", "52.1.12"],
    ["Unconditional Election", "44.8.10", "44.8.15"],
    ["Chosen in Christ Before the Foundation of the World", "48.0.3", "54.0.8"],
    ["The Doctrine of Predestination", "48.0.4", "44.7.29"],
    ["God's Electing Grace", "44.10.4", "44.10.5"],
    ["The Purpose of God According to Election", "44.8.10", "44.7.27"],
    ["Jacob Have I Loved, But Esau Have I Hated", "44.8.12", "38.0.1"],
    ["The Elect According to the Foreknowledge of God", "59.0.1", "44.7.28"],
    ["The Number of God's Elect", "65.6.8", "54.1.18"],
    ["God's Eternal Purpose in Christ Jesus", "48.2.10", "48.0.8"],
  ],
  "The Fall and Depravity of Man": [
    ["The Fall of Adam and Its Consequences", "44.4.11", "45.14.21"],
    ["The Sinful Nature of Fallen Man", "18.50.4", "48.1.2"],
    ["Total Depravity of Humanity", "0.5.4", "44.2.9"],
    ["The Inability of Man to Save Himself", "42.5.43", "23.12.22"],
    ["No Man Seeketh After God", "44.2.10", "18.13.1"],
    ["The Natural Man and Spiritual Things", "45.1.13", "44.7.6"],
    ["The Heart Is Deceitful Above All Things", "23.16.8", "23.16.9"],
    ["Dead in Trespasses and Sins", "48.1.0", "50.1.12"],
    ["The Bondage of the Human Will", "42.7.33", "44.8.15"],
    ["The Necessity of Divine Grace", "42.14.4", "48.1.4"],
  ],
  "Salvation by Grace Alone": [
    ["Salvation Is of the Lord", "31.1.8", "18.2.7"],
    ["Saved by Grace Through Faith", "48.1.7", "43.14.10"],
    ["Not of Works, Lest Any Man Should Boast", "48.1.8", "55.2.4"],
    ["Grace Reigns Through Righteousness", "44.4.20", "44.4.19"],
    ["The Gift of Eternal Life", "44.5.22", "42.9.27"],
    ["God's Mercy and Compassion", "44.8.14", "24.2.21"],
    ["Salvation According to God's Purpose", "54.0.8", "43.12.47"],
    ["The Riches of God's Grace", "48.0.6", "48.1.6"],
    ["Grace Before the Foundation of the World", "54.0.8", "48.0.3"],
    ["The Difference Between Grace and Human Merit", "44.10.5", "44.3.3"],
  ],
  "The Person and Work of Jesus Christ": [
    ["Jesus Christ: The Eternal Son of God", "42.0.0", "57.0.7"],
    ["Christ the Lamb Slain for His People", "65.12.7", "42.0.28"],
    ["The Particular Redemption of God's Elect", "39.0.20", "65.4.8"],
    ["Christ Died for His Sheep", "42.9.10", "42.9.14"],
    ["The Good Shepherd and His Sheep", "42.9.13", "18.22.0"],
    ["The Atonement of Jesus Christ", "44.4.10", "22.52.4"],
    ["The Blood of Jesus Christ", "61.0.6", "57.8.11"],
    ["The Finished Work of Christ at Calvary", "42.18.29", "57.9.13"],
    ["Christ Our Great High Priest", "57.3.13", "57.6.24"],
    ["Jesus Christ the Only Mediator", "53.1.4", "57.8.14"],
  ],
  "Regeneration and Effectual Calling": [
    ["The New Birth", "42.2.2", "59.0.22"],
    ["Born of the Spirit", "42.2.7", "42.0.12"],
    ["The Sovereign Work of the Holy Spirit", "42.2.7", "45.11.10"],
    ["Regeneration Is God's Work", "55.2.4", "58.0.17"],
    ["The Spirit Giveth Life", "42.5.62", "46.2.5"],
    ["The Effectual Calling of God's Elect", "44.7.29", "45.0.8"],
    ["The Quickening Power of God", "48.1.4", "42.4.20"],
    ["A New Heart and a New Spirit", "25.35.25", "25.35.26"],
    ["The Difference Between Regeneration and Conversion", "42.0.12", "41.21.31"],
    ["The Work of the Holy Spirit in the Believer", "44.7.15", "47.4.21"],
  ],
  "Preservation and Perseverance": [
    ["The Preservation of God's Elect", "64.0.0", "18.36.27"],
    ["No Man Can Pluck Them Out of Christ's Hand", "42.9.27", "42.9.28"],
    ["The Eternal Security of God's People", "42.5.38", "44.7.0"],
    ["God Will Never Forsake His People", "57.12.4", "4.30.7"],
    ["The Faithfulness of God", "45.9.12", "24.2.22"],
    ["Nothing Can Separate Us from the Love of Christ", "44.7.34", "44.7.38"],
    ["The Lord Shall Preserve His People", "18.120.6", "54.3.17"],
    ["Kept by the Power of God", "59.0.4", "64.0.23"],
    ["The Good Work Which God Hath Begun", "49.0.5", "18.137.7"],
    ["The Final Glory of God's Elect", "44.7.17", "50.2.3"],
  ],
  "Faith, Repentance, and Christian Experience": [
    ["Faith Is the Gift of God", "48.1.7", "49.0.28"],
    ["Repentance Granted by God", "43.10.17", "54.1.24"],
    ["The Faith of God's Elect", "55.0.0", "57.11.1"],
    ["Walking by Faith and Not by Sight", "46.4.6", "57.10.0"],
    ["Faith Without Works Is Dead", "58.1.16", "58.1.25"],
    ["Good Works as the Fruit of Grace", "48.1.9", "49.1.12"],
    ["The Evidence of Spiritual Life", "61.2.13", "47.4.21"],
    ["The Believer's Love for Christ", "59.0.7", "61.3.18"],
    ["The Assurance of Salvation", "61.4.12", "54.0.11"],
    ["The Christian's Daily Walk with God", "32.5.7", "50.1.5"],
  ],
  "The Church and the Gospel Ministry": [
    ["Christ Is the Head of the Church", "50.0.17", "48.4.22"],
    ["The Church Which Christ Purchased with His Blood", "43.19.27", "48.4.24"],
    ["The Church of the Living God", "53.2.14", "39.15.17"],
    ["The Authority of God's Word", "54.2.15", "18.118.104"],
    ["The Gospel of Jesus Christ", "44.0.15", "45.14.2"],
    ["The Preaching of the Cross", "45.0.17", "45.1.1"],
    ["The Ministry of the Word", "43.5.3", "54.3.1"],
    ["The Importance of Sound Doctrine", "55.1.0", "54.3.2"],
    ["The Fellowship of the Saints", "43.1.41", "61.0.6"],
    ["The Ordinances of the Church", "39.27.18", "45.10.25"],
  ],
  "The Glory of God and Eternal Things": [
    ["To God Alone Be the Glory", "64.0.24", "44.15.26"],
    ["God's Eternal Love for His People", "23.30.2", "48.1.3"],
    ["The Glory of Jesus Christ", "42.16.4", "57.0.2"],
    ["The Resurrection of the Dead", "45.14.51", "42.4.27"],
    ["The Second Coming of Jesus Christ", "42.13.2", "51.3.15"],
    ["The Judgment Seat of Christ", "46.4.9", "44.13.9"],
    ["The New Heaven and the New Earth", "65.20.0", "60.2.12"],
    ["The Eternal Kingdom of God", "26.1.43", "60.0.10"],
    ["The Inheritance of the Saints", "50.0.11", "59.0.3"],
    ["The Eternal Glory of God's Redeemed People", "65.20.3", "59.4.9"],
  ],
};

class BibleTopics extends StatelessWidget {
  const BibleTopics({super.key});
  @override
  Widget build(BuildContext context) {
    var number = 0;
    return Scaffold(
        appBar: AppBar(title: const Text('100 Bible Topics')),
        body: ListView(padding: EdgeInsets.only(bottom: 32 + MediaQuery.of(context).viewPadding.bottom), children: [
          const Padding(padding: EdgeInsets.all(16), child: Text('Absolute Primitive Baptist Beliefs · KJV\n"Salvation is of the LORD." — Jonah 2:9')),
          for (final c in bibleTopics.entries)
            ExpansionTile(title: Text(c.key), children: [
              for (final t in c.value) topic(context, ++number, t),
            ]),
        ]));
  }

  Widget topic(BuildContext context, int number, List<String> t) => ExpansionTile(
        key: PageStorageKey('topic$number'),
        title: Text('$number. ${t[0]}'),
        children: [
          verseTile(context, Ref.parse(t[1])),
          verseTile(context, Ref.parse(t[2])),
          TextButton.icon(
              icon: const Icon(Icons.travel_explore),
              label: const Text('Ask APB about this topic'),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AiPage(start: 'Give a KJV Bible study on the topic "${t[0]}" in natural Taglish.')))),
        ],
      );
}
