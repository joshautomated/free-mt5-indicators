//+------------------------------------------------------------------+
//|  JOSH Pivot Points: pivot, central range (CPR) and four levels on |
//|  each side, from the day, week or month that has ended.           |
//|  JOSH AUTOMATED, https://joshautomated.com/free/mt5-indicators    |
//+------------------------------------------------------------------+
#property copyright "JOSH AUTOMATED"
#property link      "https://joshautomated.com/free/mt5-indicators/pivot-points"
#property version   "1.00"
#property description "Pivot points with the central range (CPR): classic, Fibonacci or Camarilla, from the last day, week or month."
#property indicator_chart_window
#property indicator_buffers 14
#property indicator_plots   12
#property indicator_label1  "Central range"
#property indicator_type1   DRAW_FILLING
#property indicator_color1  C'60,46,20',C'60,46,20'
#property indicator_label2  "Pivot"
#property indicator_type2   DRAW_LINE
#property indicator_color2  C'224,170,64'
#property indicator_width2  2
#property indicator_label3  "R1"
#property indicator_type3   DRAW_LINE
#property indicator_color3  C'222,92,88'
#property indicator_label4  "R2"
#property indicator_type4   DRAW_LINE
#property indicator_color4  C'196,84,82'
#property indicator_label5  "R3"
#property indicator_type5   DRAW_LINE
#property indicator_color5  C'168,76,76'
#property indicator_label6  "R4"
#property indicator_type6   DRAW_LINE
#property indicator_color6  C'142,68,70'
#property indicator_label7  "S1"
#property indicator_type7   DRAW_LINE
#property indicator_color7  C'56,180,139'
#property indicator_label8  "S2"
#property indicator_type8   DRAW_LINE
#property indicator_color8  C'52,158,124'
#property indicator_label9  "S3"
#property indicator_type9   DRAW_LINE
#property indicator_color9  C'48,136,110'
#property indicator_label10 "S4"
#property indicator_type10  DRAW_LINE
#property indicator_color10 C'44,116,96'
#property indicator_label11 "Top of the range"
#property indicator_type11  DRAW_LINE
#property indicator_color11 C'150,122,66'
#property indicator_label12 "Bottom of the range"
#property indicator_type12  DRAW_LINE
#property indicator_color12 C'150,122,66'

enum ENUM_SPAN { DAY = PERIOD_D1, WEEK = PERIOD_W1, MONTH = PERIOD_MN1 };
enum ENUM_KIND { CLASSIC, FIBONACCI, CAMARILLA };
input group "Levels"
input ENUM_SPAN InpSpan  = DAY;      // From the last
input ENUM_KIND InpKind  = CLASSIC;  // Formula
input int       InpSteps = 3;        // Levels on each side (0 to 4)
input int       InpPast  = 10;       // How many past spans to show
input bool      InpSun   = true;     // Leave a short Sunday candle out
input bool      InpNames = true;     // Write the names and prices
input group "Alerts, when the candle has closed"
input bool      InpAlert = false;    // Price crosses the pivot, R1 or S1
input bool      InpPush  = false;    // Also to my phone

const string PRE = "JOSH_PP_";
double fa[], fb[], p0[], r1[], r2[], r3[], r4[], s1[], s2[], s3[], s4[], tc[], bc[], side[];
datetime told = 0;

color Thin(const color c, const double part)
  {
   uint b = (uint)ChartGetInteger(0, CHART_COLOR_BACKGROUND), f = (uint)c, r = 0;
   for(int k = 0; k < 24; k += 8) r |= (uint)MathRound(((b >> k) & 255) * (1 - part) + ((f >> k) & 255) * part) << k;
   return (color)r;
  }
int OnInit()
  {
   SetIndexBuffer(0, fa); SetIndexBuffer(1, fb); SetIndexBuffer(2, p0); SetIndexBuffer(3, r1); SetIndexBuffer(4, r2); SetIndexBuffer(5, r3); SetIndexBuffer(6, r4); SetIndexBuffer(7, s1); SetIndexBuffer(8, s2); SetIndexBuffer(9, s3); SetIndexBuffer(10, s4); SetIndexBuffer(11, tc); SetIndexBuffer(12, bc); SetIndexBuffer(13, side, INDICATOR_CALCULATIONS);
   for(int i = 0; i < 12; i++) { PlotIndexSetDouble(i, PLOT_EMPTY_VALUE, EMPTY_VALUE); PlotIndexSetInteger(i, PLOT_DRAW_TYPE, i == 0 ? DRAW_FILLING : DRAW_LINE); }
   PlotIndexSetInteger(0, PLOT_SHOW_DATA, false); color t = Thin(C'224,170,64', .22); PlotIndexSetInteger(0, PLOT_COLOR_INDEXES, 2); PlotIndexSetInteger(0, PLOT_LINE_COLOR, 0, t); PlotIndexSetInteger(0, PLOT_LINE_COLOR, 1, t);
   IndicatorSetInteger(INDICATOR_DIGITS, _Digits); IndicatorSetString(INDICATOR_SHORTNAME, "JOSH Pivot Points");
   if(PeriodSeconds(_Period) >= PeriodSeconds((ENUM_TIMEFRAMES)InpSpan)) Print("JOSH Pivot Points: choose a chart below one day, week or month.");
   return INIT_SUCCEEDED;
  }
void OnDeinit(const int reason) { ObjectsDeleteAll(0, PRE); }
double Level(const int n, const bool above, const double h, const double l, const double c)
  {
   double r = h - l, p = (h + l + c) / 3, s = above ? 1 : -1;
   if(InpKind == FIBONACCI) return p + s * r * (n == 1 ? .382 : n == 2 ? .618 : n == 3 ? 1. : 1.618);
   if(InpKind == CAMARILLA) return c + s * r * 1.1 / (n == 1 ? 12 : n == 2 ? 6 : n == 3 ? 4 : 2);
   return n == 1 ? 2 * p - (above ? l : h) : n == 2 ? p + s * r : (above ? h : l) + s * (n - 1) * (above ? p - l : h - p);
  }
void Name(const string id, const datetime t, const double y, const color c)
  {
   string n = PRE + id; if(y == EMPTY_VALUE) { ObjectDelete(0, n); return; }
   if(ObjectFind(0, n) < 0) { ObjectCreate(0, n, OBJ_TEXT, 0, t, y); ObjectSetInteger(0, n, OBJPROP_ANCHOR, ANCHOR_LEFT); ObjectSetInteger(0, n, OBJPROP_SELECTABLE, false); ObjectSetInteger(0, n, OBJPROP_HIDDEN, true); ObjectSetInteger(0, n, OBJPROP_FONTSIZE, 9); }
   ObjectMove(0, n, 0, t, y); ObjectSetString(0, n, OBJPROP_TEXT, "  " + id + "  " + DoubleToString(y, _Digits)); ObjectSetInteger(0, n, OBJPROP_COLOR, c);
  }
int OnCalculate(const int total, const int prev, const datetime &time[], const double &open[], const double &high[], const double &low[], const double &close[], const long &tick[], const long &vol[], const int &spread[])
  {
   ENUM_TIMEFRAMES tf = (ENUM_TIMEFRAMES)InpSpan; if(total < 3 || PeriodSeconds(_Period) >= PeriodSeconds(tf)) return 0;
   MqlRates d[]; ArraySetAsSeries(d, true); int have = CopyRates(_Symbol, tf, 0, InpPast * 2 + 6, d); if(have < 3) return 0; // the broker's days are still on their way
   int seen = 0, k = 0; datetime from = 0; double lv[11]; ArrayInitialize(lv, EMPTY_VALUE); datetime cur = 0;
   datetime oldest = d[MathMin(have - 3, InpPast)].time; int start = prev > 1 ? prev - 1 : 0;
   for(int i = start; i < total; i++)
     {
      fa[i] = fb[i] = p0[i] = r1[i] = r2[i] = r3[i] = r4[i] = s1[i] = s2[i] = s3[i] = s4[i] = tc[i] = bc[i] = EMPTY_VALUE; side[i] = i == 0 ? 0 : side[i - 1];
      if(time[i] < oldest) continue;
      // the span this candle lies in, and the finished one before it
      k = 0; while(k < have - 2 && d[k].time > time[i]) k++;
      bool fresh = i == 0 || time[i - 1] < d[k].time;
      if(d[k].time != cur)
        {
         cur = d[k].time; int b = k + 1; MqlDateTime w; TimeToStruct(d[b].time, w); if(InpSpan == DAY && InpSun && w.day_of_week == 0 && b + 1 < have) b++;
         double h = d[b].high, l = d[b].low, c = d[b].close, p = (h + l + c) / 3, m = (h + l) / 2; lv[0] = p; lv[9] = 2 * p - m; lv[10] = m;
         for(int n = 1; n <= 4; n++) { lv[n] = n <= InpSteps ? Level(n, true, h, l, c) : EMPTY_VALUE; lv[n + 4] = n <= InpSteps ? Level(n, false, h, l, c) : EMPTY_VALUE; }
        }
      if(fresh) { side[i] = 1 - side[i]; continue; } // empty on the first candle, so that yesterday's line does not run into today's
      p0[i] = lv[0]; r1[i] = lv[1]; r2[i] = lv[2]; r3[i] = lv[3]; r4[i] = lv[4]; s1[i] = lv[5]; s2[i] = lv[6]; s3[i] = lv[7]; s4[i] = lv[8]; tc[i] = MathMax(lv[9], lv[10]); bc[i] = MathMin(lv[9], lv[10]); bool odd = side[i] > .5; fa[i] = odd ? tc[i] : bc[i]; fb[i] = odd ? bc[i] : tc[i]; // the sides change places: so the shade does not run on into the next day
     }
   if(InpNames)
     {
      datetime t = time[total - 1] + 2 * PeriodSeconds(_Period); color up = C'222,92,88', dn = C'56,180,139';
      Name("P", t, lv[0], C'224,170,64'); Name("R1", t, lv[1], up); Name("R2", t, lv[2], up); Name("R3", t, lv[3], up); Name("R4", t, lv[4], up); Name("S1", t, lv[5], dn); Name("S2", t, lv[6], dn); Name("S3", t, lv[7], dn); Name("S4", t, lv[8], dn);
     }
   int c = total - 2;
   if(InpAlert && prev > 0 && c > 1 && told != time[c] && p0[c] != EMPTY_VALUE && p0[c - 1] != EMPTY_VALUE)
     {
      string hit = (close[c] > p0[c]) != (close[c - 1] > p0[c - 1]) ? "crossed the pivot" : r1[c] != EMPTY_VALUE && close[c] > r1[c] && close[c - 1] <= r1[c - 1] ? "went above R1" : s1[c] != EMPTY_VALUE && close[c] < s1[c] && close[c - 1] >= s1[c - 1] ? "went below S1" : "";
      if(hit != "") { told = time[c]; string m = _Symbol + " " + StringSubstr(EnumToString(_Period), 7) + ": price " + hit + " at " + DoubleToString(close[c], _Digits); Alert(m); if(InpPush) SendNotification(m); }
     }
   return total;
  }
//+------------------------------------------------------------------+
