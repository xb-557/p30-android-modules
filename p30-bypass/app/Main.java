package org.teclast.p30.bypass;
import android.app.*;
import android.content.*;
import android.os.*;
import android.view.*;
import android.widget.*;
import android.util.AtomicFile;
import java.io.*;
import java.nio.charset.StandardCharsets;
import java.util.Locale;

public class Main extends Activity {
    LinearLayout box;
    TextView info, message;
    RadioGroup modes;
    EditText low, high;
    AtomicFile file;
    String[] keys={"stock","bypass","window"};
    int dp(int x){return Math.round(x*getResources().getDisplayMetrics().density);}
    TextView text(String s,int size) {
        TextView v=new TextView(this);
        v.setTextSize(size); v.setTextColor(0xff18343c); v.setText(s);
        v.setPadding(0,dp(10),0,dp(10)); box.addView(v); return v;
    }
    EditText field(String label,int value){
        text(label,16);
        EditText v=new EditText(this);
        v.setInputType(2); v.setSingleLine(); v.setText(""+value);
        box.addView(v); return v;
    }
    void syncFields(){
        boolean enabled=modes.getCheckedRadioButtonId()==3;
        low.setEnabled(enabled); high.setEnabled(enabled);
    }
    protected void onCreate(Bundle b){
        super.onCreate(b);
        ScrollView scroll=new ScrollView(this);
        box=new LinearLayout(this); box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(dp(26),dp(42),dp(26),dp(56));
        scroll.addView(box); setContentView(scroll);
        text("P30 充电设置",28);
        info=text("",17); info.setTextColor(0xff006c60);
        file=new AtomicFile(new File(createDeviceProtectedStorageContext().getFilesDir(),"mode"));
        int choice=0,l=60,h=85;
        try{
            String[] data=new String(file.readFully(),StandardCharsets.US_ASCII).trim().split(" ");
            l=Integer.parseInt(data[1]); h=Integer.parseInt(data[2]);
            for(int i=0;i<3;i++)if(keys[i].equals(data[0]))choice=i;
        }catch(Exception ignored){}
        modes=new RadioGroup(this); box.addView(modes);
        String[] labels={"原厂控制","常驻旁路 · 低电量时允许充电","自定义充电区间"};
        for(int i=0;i<3;i++){
            RadioButton r=new RadioButton(this); r.setId(i+1);
            r.setText(labels[i]); r.setTextSize(17); r.setMinHeight(dp(52)); modes.addView(r);
        }
        modes.check(choice+1);
        low=field("恢复充电（%）",l); high=field("暂停充电（%）",h);
        modes.setOnCheckedChangeListener((g,id)->syncFields()); syncFields();
        Button apply=new Button(this); apply.setText("保存设置"); box.addView(apply);
        message=text("",15);
        apply.setOnClickListener(v->save());
        text("依赖 Magisk 的 P30 旁路充电模块。常驻旁路在 20% 及以下允许充电，回到 25% 后暂停。区间模式按电量计读数控制，处于上下限之间时保持原状态。原厂温控始终有效。",15);
    }
    void save(){
        int l=60,h=85;
        int i=modes.getCheckedRadioButtonId()-1;
        try{
            l=Integer.parseInt(low.getText().toString()); h=Integer.parseInt(high.getText().toString());
            if(l<25||h>100||h-l<5)throw new NumberFormatException();
        }catch(NumberFormatException e){
            if(i==2){message.setText("请填写 25 至 100 的整数，上限至少比下限高 5。");return;}
            l=60; h=85;
        }
        FileOutputStream f=null;
        try{
            f=file.startWrite();
            f.write((keys[i]+" "+l+" "+h+"\n").getBytes(StandardCharsets.US_ASCII));
            file.finishWrite(f);
            message.setText("已保存。模块运行时约 8 秒内检查新设置。");
        }catch(IOException e){file.failWrite(f); message.setText("保存失败，请重试。");}
    }
    Runnable refresh=new Runnable(){
        public void run(){
            Intent i=registerReceiver(null,new IntentFilter(Intent.ACTION_BATTERY_CHANGED));
            int ma=((BatteryManager)getSystemService(BATTERY_SERVICE)).getIntProperty(BatteryManager.BATTERY_PROPERTY_CURRENT_NOW);
            if(i!=null)info.setText(String.format(Locale.CHINA,"系统电量 %d%%   ·   %s   ·   %s",i.getIntExtra("level",0),i.getIntExtra("plugged",0)==0?"未接电":"已接电",ma==Integer.MIN_VALUE?"电流未知":(ma/1000)+" mA"));
            info.postDelayed(this,2500);
        }
    };
    protected void onResume(){super.onResume(); refresh.run();}
    protected void onPause(){info.removeCallbacks(refresh); super.onPause();}
}
