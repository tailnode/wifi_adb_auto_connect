package com.autowifiadb.connects;
import android.app.*;
import android.os.*;
import android.provider.Settings;
import android.widget.*;
import android.content.*;
import android.view.*;
public class Main extends Activity {
 TextView info;Button toggle;
 Runnable refresh=new Runnable(){public void run(){
  boolean on=Boot.enabled(Main.this);
  info.setText((checkSelfPermission("android.permission.WRITE_SECURE_SETTINGS")!=0?"缺少系统设置授权":Watch.running?"自动恢复运行中":on?"正在启动":"自动恢复已暂停")+"   ·   无线调试"+(Settings.Global.getInt(getContentResolver(),Watch.KEY,0)==1?"已开启":"已关闭"));
  toggle.setText(on?"暂停自动恢复":"启用自动恢复");info.postDelayed(this,1000);
 }};
 protected void onCreate(Bundle b){
  super.onCreate(b);
  LinearLayout l=new LinearLayout(this);l.setGravity(Gravity.CENTER);l.setOrientation(1);l.setBackgroundColor(0xff071331);
  ImageView icon=new ImageView(this);icon.setImageResource(getApplicationInfo().icon);
  int s=(int)(88*getResources().getDisplayMetrics().density);l.addView(icon,s,s);
  TextView title=new TextView(this);title.setText("无线 ADB");title.setTextSize(28);title.setTextColor(-1);l.addView(title);
  info=new TextView(this);info.setTextSize(18);info.setTextColor(0xff58eed4);info.setPadding(0,20,0,20);l.addView(info);
  toggle=new Button(this);l.addView(toggle);
  TextView note=new TextView(this);note.setText("开机、唤醒或 Wi-Fi 重连时恢复调试\n仅在可信网络使用。暂停不会关闭当前连接。");note.setGravity(Gravity.CENTER);note.setTextColor(0xffbdc9ea);l.addView(note);
  setContentView(l);
  toggle.setOnClickListener(v->{getSharedPreferences("cfg",0).edit().putBoolean("auto",!Boot.enabled(this)).apply();sync();info.removeCallbacks(refresh);refresh.run();});
  sync();
 }
 void sync(){Intent i=new Intent(this,Watch.class).setAction("manual");if(Boot.enabled(this))startForegroundService(i);else stopService(i);}
 protected void onResume(){super.onResume();refresh.run();}
 protected void onPause(){info.removeCallbacks(refresh);super.onPause();}
}
