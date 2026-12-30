//+------------------------------------------------------------------+
//|  JOSH Moving Average Alert: two averages, the band between them,  |
//|  a mark on each cross and an alert when price touches one.        |
//|  JOSH AUTOMATED, https://joshautomated.com/free/mt5-indicators    |
//+------------------------------------------------------------------+
#property copyright "JOSH AUTOMATED"
#property link      "https://joshautomated.com/free/mt5-indicators/moving-average-alert"
#property version   "1.00"
#property description "Two moving averages with alerts: they cross, or price touches one. Crosses count when the candle has closed."
#property indicator_chart_window
#property indicator_buffers 6
#property indicator_plots   5
#property indicator_label1  "Band"
#property indicator_type1   DRAW_FILLING
#property indicator_color1  C'16,48,40',C'58,26,28'
#property indicator_label2  "Fast"
#property indicator_type2   DRAW_LINE
#property indicator_color2  C'224,170,64'
#property indicator_width2  2
#property indicator_label3  "Slow"
#property indicator_type3   DRAW_LINE
#property indicator_color3  C'112,152,232'
#property indicator_width3  2
#property indicator_label4  "Cross up"
#property indicator_type4   DRAW_ARROW
#property indicator_color4  C'56,180,139'
#property indicator_width4  2
#property indicator_label5  "Cross down"
#property indicator_type5   DRAW_ARROW
#property indicator_color5  C'222,92,88'
#property indicator_width5  2

enum ENUM_AVERAGE { EMA, SMA, SMMA, LWMA, HMA };
input group "Fast average"
input ENUM_AVERAGE InpKind1 = EMA;  // Kind
input int          InpLen1  = 20;   // Candles
input group "Slow average"
input ENUM_AVERAGE InpKind2 = EMA;  // Kind
input int          InpLen2  = 50;   // Candles
input group "Alerts"
input bool InpCross  = true;        // The averages cross (candle closed)
input bool InpTouch1 = false;       // Price touches the fast one
input bool InpTouch2 = false;       // Price touches the slow one
input bool InpScreen = false;       // On the screen
input bool InpPush   = false;       // To my phone

double fa[], fb[], fast[], slow[], up[], dn[]; datetime told = 0, touched = 0;

color Thin(const color c, const double part)
  {
   uint b = (uint)ChartGetInteger(0, CHART_COLOR_BACKGROUND), f = (uint)c, r = 0;
   for(int k = 0; k < 24; k += 8) r |= (uint)MathRound(((b >> k) & 255) * (1 - part) + ((f >> k) & 255) * part) << k;
   return (color)r;
  }
double Weighted(const double &x[], const int i, const int n) { double a = 0; for(int k = 0; k < n; k++) a += x[i - k] * (n - k); return a / (n * (n + 1) / 2.0); }
double Next(const ENUM_AVERAGE kind, const int n, const double &x[], const double &line[], const int i)
  {
   if(kind == HMA) { int h = MathMax(1, n / 2), q = MathMax(1, (int)MathFloor(MathSqrt(n))); if(i < n + q) return x[i]; double a = 0; for(int k = 0; k < q; k++) a += (2 * Weighted(x, i - k, h) - Weighted(x, i - k, n)) * (q - k); return a / (q * (q + 1) / 2.0); }
   if(i < n - 1) return x[i];
   if(kind == LWMA) return Weighted(x, i, n);
   if(kind == SMA || i == n - 1) { double a = 0; for(int k = 0; k < n; k++) a += x[i - k]; return a / n; } // the others start from the plain average, as on TradingView
   return kind == EMA ? line[i - 1] + (x[i] - line[i - 1]) * 2 / (n + 1) : (line[i - 1] * (n - 1) + x[i]) / n;
  }
int OnInit()
  {
   if(InpLen1 < 1 || InpLen2 < 1) return INIT_PARAMETERS_INCORRECT;
   SetIndexBuffer(0, fa); SetIndexBuffer(1, fb); SetIndexBuffer(2, fast); SetIndexBuffer(3, slow); SetIndexBuffer(4, up); SetIndexBuffer(5, dn);
   PlotIndexSetInteger(0, PLOT_LINE_COLOR, 0, Thin(C'56,180,139', .22)); PlotIndexSetInteger(0, PLOT_LINE_COLOR, 1, Thin(C'222,92,88', .22)); PlotIndexSetInteger(0, PLOT_SHOW_DATA, false);
   PlotIndexSetInteger(3, PLOT_ARROW, 233); PlotIndexSetInteger(4, PLOT_ARROW, 234); PlotIndexSetInteger(3, PLOT_ARROW_SHIFT, 16); PlotIndexSetInteger(4, PLOT_ARROW_SHIFT, -16);
   int most = MathMax(InpLen1, InpLen2); for(int i = 0; i < 5; i++) { PlotIndexSetDouble(i, PLOT_EMPTY_VALUE, EMPTY_VALUE); PlotIndexSetInteger(i, PLOT_DRAW_BEGIN, i == 1 ? InpLen1 : i == 2 ? InpLen2 : most); }
   IndicatorSetInteger(INDICATOR_DIGITS, _Digits); IndicatorSetString(INDICATOR_SHORTNAME, "JOSH Average Cross (" + (string)InpLen1 + ", " + (string)InpLen2 + ")"); return INIT_SUCCEEDED;
  }
void Say(const string what, const double at) { string m = _Symbol + " " + StringSubstr(EnumToString(_Period), 7) + ": " + what + " at " + DoubleToString(at, _Digits); if(InpScreen) Alert(m); if(InpPush) SendNotification(m); }
int OnCalculate(const int total, const int prev, const datetime &time[], const double &open[], const double &high[], const double &low[], const double &close[], const long &tick[], const long &vol[], const int &spread[])
  {
   int most = MathMax(InpLen1, InpLen2); if(total < most + 3) return 0;
   for(int i = prev > 1 ? prev - 1 : 0; i < total; i++)
     {
      fast[i] = fa[i] = Next(InpKind1, InpLen1, close, fast, i); slow[i] = fb[i] = Next(InpKind2, InpLen2, close, slow, i); up[i] = dn[i] = EMPTY_VALUE; if(i <= most) continue;
      if(fast[i] > slow[i] && fast[i - 1] <= slow[i - 1]) up[i] = low[i]; if(fast[i] < slow[i] && fast[i - 1] >= slow[i - 1]) dn[i] = high[i];
     }
   int c = total - 2, n = total - 1; if(prev == 0) return total;
   if(InpCross && told != time[c] && (up[c] != EMPTY_VALUE || dn[c] != EMPTY_VALUE)) { told = time[c]; Say(up[c] != EMPTY_VALUE ? "the fast average crossed above the slow one" : "the fast average crossed below the slow one", close[c]); }
   if(touched != time[n] && ((InpTouch1 && high[n] >= fast[n] && low[n] <= fast[n]) || (InpTouch2 && high[n] >= slow[n] && low[n] <= slow[n]))) { touched = time[n]; Say("price touched a moving average", close[n]); }
   return total;
  }
//+------------------------------------------------------------------+
