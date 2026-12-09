import Foundation

/// 房早逐搏分数模型（梯度提升树，200 棵、深度 3）。
/// 训练数据：MIT-BIH（MLII，不含 232）+ INCART（Lead I）全部逐搏标注；INCART 按病人 4 折交叉验证见 项目记录 V0.72。
/// 特征顺序：prem, post, wr, corr, amp, qa, ta, pnn, pc, pa, psnr。
/// 阈值 -0.08：与室早规则合计，CinC 正常记录报早搏 ≤ 4.5%。只对候选心搏打分（提前 < 0.95、NN 提前 < 0.95、相关 < 0.85 或宽度比 ≥ 1.3）。
/// 由 tools/train-pac.js 生成，不要手改。
enum PACModel {
    private static func pacTree0(_ f: [Double]) -> Double {
        if f[7] <= 0.78200 {
            if f[3] <= 0.86600 {
                if f[3] <= 0.78800 {
                    return -0.19556
                } else {
                    return -0.14426
                }
            } else {
                if f[1] <= 1.01600 {
                    return -0.14698
                } else {
                    return 0.06269
                }
            }
        } else {
            if f[7] <= 0.86300 {
                if f[1] <= 1.03900 {
                    return -0.19221
                } else {
                    return -0.16639
                }
            } else {
                if f[0] <= 0.74700 {
                    return -0.19192
                } else {
                    return -0.19888
                }
            }
        }
    }

    private static func pacTree1(_ f: [Double]) -> Double {
        if f[7] <= 0.78200 {
            if f[3] <= 0.86600 {
                if f[3] <= 0.78800 {
                    return -0.17777
                } else {
                    return -0.13064
                }
            } else {
                if f[1] <= 1.01600 {
                    return -0.13306
                } else {
                    return 0.05649
                }
            }
        } else {
            if f[7] <= 0.82300 {
                if f[3] <= 0.82700 {
                    return -0.17915
                } else {
                    return -0.13369
                }
            } else {
                if f[1] <= 1.08200 {
                    return -0.18091
                } else {
                    return -0.17481
                }
            }
        }
    }

    private static func pacTree2(_ f: [Double]) -> Double {
        if f[7] <= 0.78200 {
            if f[3] <= 0.86600 {
                if f[3] <= 0.73600 {
                    return -0.16508
                } else {
                    return -0.12801
                }
            } else {
                if f[1] <= 1.02600 {
                    return -0.11834
                } else {
                    return 0.05356
                }
            }
        } else {
            if f[7] <= 0.86300 {
                if f[1] <= 1.00300 {
                    return -0.16304
                } else {
                    return -0.13821
                }
            } else {
                if f[0] <= 0.74700 {
                    return -0.16070
                } else {
                    return -0.16729
                }
            }
        }
    }

    private static func pacTree3(_ f: [Double]) -> Double {
        if f[7] <= 0.78200 {
            if f[3] <= 0.86600 {
                if f[3] <= 0.82700 {
                    return -0.15278
                } else {
                    return -0.08935
                }
            } else {
                if f[1] <= 1.03900 {
                    return -0.10570
                } else {
                    return 0.05115
                }
            }
        } else {
            if f[7] <= 0.82300 {
                if f[3] <= 0.78800 {
                    return -0.15678
                } else {
                    return -0.11136
                }
            } else {
                if f[0] <= 0.86300 {
                    return -0.15107
                } else {
                    return -0.15681
                }
            }
        }
    }

    private static func pacTree4(_ f: [Double]) -> Double {
        if f[7] <= 0.62700 {
            if f[3] <= 0.86600 {
                if f[3] <= 0.78800 {
                    return -0.14321
                } else {
                    return -0.08054
                }
            } else {
                if f[6] <= -0.00340 {
                    return -0.08189
                } else {
                    return 0.09329
                }
            }
        } else {
            if f[7] <= 0.82300 {
                if f[3] <= 0.82700 {
                    return -0.14622
                } else {
                    return -0.07834
                }
            } else {
                if f[1] <= 1.08200 {
                    return -0.14833
                } else {
                    return -0.14195
                }
            }
        }
    }

    private static func pacTree5(_ f: [Double]) -> Double {
        if f[7] <= 0.78200 {
            if f[3] <= 0.86600 {
                if f[3] <= 0.73600 {
                    return -0.13904
                } else {
                    return -0.10112
                }
            } else {
                if f[10] <= 7.98000 {
                    return -0.09131
                } else {
                    return 0.05542
                }
            }
        } else {
            if f[7] <= 0.86300 {
                if f[1] <= 1.03900 {
                    return -0.13662
                } else {
                    return -0.10863
                }
            } else {
                if f[0] <= 0.74700 {
                    return -0.13419
                } else {
                    return -0.14139
                }
            }
        }
    }

    private static func pacTree6(_ f: [Double]) -> Double {
        if f[7] <= 0.82300 {
            if f[3] <= 0.82700 {
                if f[3] <= 0.67500 {
                    return -0.13430
                } else {
                    return -0.11266
                }
            } else {
                if f[1] <= 1.03900 {
                    return -0.10296
                } else {
                    return 0.03573
                }
            }
        } else {
            if f[1] <= 1.08200 {
                return -0.13573
            } else {
                if f[3] <= 0.73600 {
                    return -0.13580
                } else {
                    return -0.11981
                }
            }
        }
    }

    private static func pacTree7(_ f: [Double]) -> Double {
        if f[7] <= 0.82300 {
            if f[3] <= 0.82700 {
                if f[3] <= 0.67500 {
                    return -0.12928
                } else {
                    return -0.10686
                }
            } else {
                if f[1] <= 1.00300 {
                    return -0.10430
                } else {
                    return 0.02641
                }
            }
        } else {
            if f[0] <= 0.86300 {
                if f[1] <= 1.03900 {
                    return -0.12946
                } else {
                    return -0.11413
                }
            } else {
                return -0.13102
            }
        }
    }

    private static func pacTree8(_ f: [Double]) -> Double {
        if f[7] <= 0.62700 {
            if f[3] <= 0.86600 {
                if f[3] <= 0.78800 {
                    return -0.12048
                } else {
                    return -0.05697
                }
            } else {
                if f[6] <= 0.00180 {
                    return -0.05095
                } else {
                    return 0.09465
                }
            }
        } else {
            if f[7] <= 0.82300 {
                if f[3] <= 0.90400 {
                    return -0.12164
                } else {
                    return -0.05760
                }
            } else {
                if f[0] <= 0.86300 {
                    return -0.11938
                } else {
                    return -0.12694
                }
            }
        }
    }

    private static func pacTree9(_ f: [Double]) -> Double {
        if f[7] <= 0.82300 {
            if f[3] <= 0.82700 {
                if f[3] <= 0.67500 {
                    return -0.12133
                } else {
                    return -0.09625
                }
            } else {
                if f[1] <= 1.03900 {
                    return -0.08779
                } else {
                    return 0.03143
                }
            }
        } else {
            if f[1] <= 1.08200 {
                if f[7] <= 0.86300 {
                    return -0.11504
                } else {
                    return -0.12358
                }
            } else {
                if f[3] <= 0.73600 {
                    return -0.12320
                } else {
                    return -0.10417
                }
            }
        }
    }

    private static func pacTree10(_ f: [Double]) -> Double {
        if f[7] <= 0.82300 {
            if f[3] <= 0.82700 {
                if f[3] <= 0.67500 {
                    return -0.11803
                } else {
                    return -0.09171
                }
            } else {
                if f[0] <= 0.59200 {
                    return 0.06611
                } else {
                    return -0.06187
                }
            }
        } else {
            if f[0] <= 0.86300 {
                if f[1] <= 1.03900 {
                    return -0.11849
                } else {
                    return -0.09980
                }
            } else {
                if f[9] <= 0.71400 {
                    return -0.11895
                } else {
                    return -0.12148
                }
            }
        }
    }

    private static func pacTree11(_ f: [Double]) -> Double {
        if f[7] <= 0.82300 {
            if f[3] <= 0.82700 {
                if f[3] <= 0.67500 {
                    return -0.11509
                } else {
                    return -0.08742
                }
            } else {
                if f[10] <= 7.98000 {
                    return -0.08000
                } else {
                    return 0.03843
                }
            }
        } else {
            if f[0] <= 0.86300 {
                if f[1] <= 1.03900 {
                    return -0.11563
                } else {
                    return -0.09597
                }
            } else {
                if f[9] <= 0.71400 {
                    return -0.11620
                } else {
                    return -0.11889
                }
            }
        }
    }

    private static func pacTree12(_ f: [Double]) -> Double {
        if f[7] <= 0.82300 {
            if f[3] <= 0.82700 {
                if f[3] <= 0.67500 {
                    return -0.11245
                } else {
                    return -0.08333
                }
            } else {
                if f[1] <= 1.00300 {
                    return -0.08667
                } else {
                    return 0.02638
                }
            }
        } else {
            if f[0] <= 0.86300 {
                if f[1] <= 1.03900 {
                    return -0.11307
                } else {
                    return -0.09233
                }
            } else {
                if f[9] <= 0.71400 {
                    return -0.11375
                } else {
                    return -0.11664
                }
            }
        }
    }

    private static func pacTree13(_ f: [Double]) -> Double {
        if f[7] <= 0.82300 {
            if f[3] <= 0.86600 {
                if f[3] <= 0.73600 {
                    return -0.10902
                } else {
                    return -0.06809
                }
            } else {
                if f[10] <= 7.13000 {
                    return -0.07570
                } else {
                    return 0.03954
                }
            }
        } else {
            if f[1] <= 1.08200 {
                if f[7] <= 0.86300 {
                    return -0.10172
                } else {
                    return -0.11355
                }
            } else {
                if f[3] <= 0.73600 {
                    return -0.11297
                } else {
                    return -0.08755
                }
            }
        }
    }

    private static func pacTree14(_ f: [Double]) -> Double {
        if f[7] <= 0.82300 {
            if f[3] <= 0.82700 {
                if f[3] <= 0.67500 {
                    return -0.10786
                } else {
                    return -0.07544
                }
            } else {
                if f[9] <= 0.71400 {
                    return 0.02130
                } else {
                    return -0.10006
                }
            }
        } else {
            if f[0] <= 0.86300 {
                if f[1] <= 1.03900 {
                    return -0.10860
                } else {
                    return -0.08474
                }
            } else {
                if f[9] <= 0.71400 {
                    return -0.10953
                } else {
                    return -0.11294
                }
            }
        }
    }

    private static func pacTree15(_ f: [Double]) -> Double {
        if f[7] <= 0.82300 {
            if f[3] <= 0.78800 {
                if f[1] <= 1.22100 {
                    return -0.08816
                } else {
                    return -0.11009
                }
            } else {
                if f[0] <= 0.59200 {
                    return 0.05847
                } else {
                    return -0.05049
                }
            }
        } else {
            if f[0] <= 0.86300 {
                if f[1] <= 1.03900 {
                    return -0.10664
                } else {
                    return -0.08143
                }
            } else {
                if f[9] <= 0.71400 {
                    return -0.10769
                } else {
                    return -0.11138
                }
            }
        }
    }

    private static func pacTree16(_ f: [Double]) -> Double {
        if f[7] <= 0.82300 {
            if f[3] <= 0.86600 {
                if f[3] <= 0.67500 {
                    return -0.10392
                } else {
                    return -0.06428
                }
            } else {
                if f[1] <= 1.08200 {
                    return -0.06213
                } else {
                    return 0.04513
                }
            }
        } else {
            if f[0] <= 0.86300 {
                if f[1] <= 1.03900 {
                    return -0.10480
                } else {
                    return -0.07817
                }
            } else {
                if f[9] <= 0.71400 {
                    return -0.10598
                } else {
                    return -0.10998
                }
            }
        }
    }

    private static func pacTree17(_ f: [Double]) -> Double {
        if f[7] <= 0.82300 {
            if f[3] <= 0.78800 {
                if f[1] <= 1.22100 {
                    return -0.08191
                } else {
                    return -0.10701
                }
            } else {
                if f[9] <= 0.71400 {
                    return 0.01941
                } else {
                    return -0.09086
                }
            }
        } else {
            if f[0] <= 0.86300 {
                if f[1] <= 1.03900 {
                    return -0.10307
                } else {
                    return -0.07495
                }
            } else {
                if f[9] <= 0.71400 {
                    return -0.10438
                } else {
                    return -0.10873
                }
            }
        }
    }

    private static func pacTree18(_ f: [Double]) -> Double {
        if f[7] <= 0.86300 {
            if f[3] <= 0.82700 {
                if f[3] <= 0.67500 {
                    return -0.10070
                } else {
                    return -0.06570
                }
            } else {
                if f[1] <= 1.00300 {
                    return -0.07684
                } else {
                    return 0.02408
                }
            }
        } else {
            if f[0] <= 0.74700 {
                if f[3] <= 0.73600 {
                    return -0.10453
                } else {
                    return -0.05736
                }
            } else {
                if f[9] <= 0.71400 {
                    return -0.10234
                } else {
                    return -0.10768
                }
            }
        }
    }

    private static func pacTree19(_ f: [Double]) -> Double {
        if f[7] <= 0.86300 {
            if f[3] <= 0.78800 {
                if f[7] <= 0.53300 {
                    return -0.05488
                } else {
                    return -0.09949
                }
            } else {
                if f[9] <= 0.60000 {
                    return 0.01906
                } else {
                    return -0.08229
                }
            }
        } else {
            if f[1] <= 1.08200 {
                if f[9] <= 0.25700 {
                    return -0.10088
                } else {
                    return -0.10648
                }
            } else {
                if f[3] <= 0.73600 {
                    return -0.10344
                } else {
                    return -0.07334
                }
            }
        }
    }

    private static func pacTree20(_ f: [Double]) -> Double {
        if f[7] <= 0.86300 {
            if f[3] <= 0.78800 {
                if f[7] <= 0.53300 {
                    return -0.05188
                } else {
                    return -0.09778
                }
            } else {
                if f[10] <= 7.98000 {
                    return -0.06506
                } else {
                    return 0.03024
                }
            }
        } else {
            if f[0] <= 0.74700 {
                if f[3] <= 0.73600 {
                    return -0.10145
                } else {
                    return -0.04887
                }
            } else {
                if f[9] <= 0.71400 {
                    return -0.09937
                } else {
                    return -0.10573
                }
            }
        }
    }

    private static func pacTree21(_ f: [Double]) -> Double {
        if f[7] <= 0.86300 {
            if f[3] <= 0.73600 {
                if f[4] <= 0.94900 {
                    return -0.07821
                } else {
                    return -0.10451
                }
            } else {
                if f[9] <= 0.60000 {
                    return 0.01798
                } else {
                    return -0.07729
                }
            }
        } else {
            if f[1] <= 1.08200 {
                if f[9] <= 0.25700 {
                    return -0.09801
                } else {
                    return -0.10465
                }
            } else {
                if f[3] <= 0.73600 {
                    return -0.10068
                } else {
                    return -0.06645
                }
            }
        }
    }

    private static func pacTree22(_ f: [Double]) -> Double {
        if f[0] <= 0.80600 {
            if f[3] <= 0.86600 {
                if f[3] <= 0.67500 {
                    return -0.09620
                } else {
                    return -0.05552
                }
            } else {
                if f[1] <= 1.05800 {
                    return -0.05399
                } else {
                    return 0.05941
                }
            }
        } else {
            if f[0] <= 0.86300 {
                if f[1] <= 1.01600 {
                    return -0.09879
                } else {
                    return -0.05842
                }
            } else {
                if f[9] <= 0.71400 {
                    return -0.09753
                } else {
                    return -0.10407
                }
            }
        }
    }

    private static func pacTree23(_ f: [Double]) -> Double {
        if f[7] <= 0.86300 {
            if f[0] <= 0.59200 {
                if f[5] <= 0.01220 {
                    return -0.08374
                } else {
                    return 0.06722
                }
            } else {
                if f[10] <= 4.99000 {
                    return -0.10039
                } else {
                    return -0.03373
                }
            }
        } else {
            if f[1] <= 1.08200 {
                if f[9] <= 0.25700 {
                    return -0.09521
                } else {
                    return -0.10308
                }
            } else {
                if f[3] <= 0.73600 {
                    return -0.09814
                } else {
                    return -0.05983
                }
            }
        }
    }

    private static func pacTree24(_ f: [Double]) -> Double {
        if f[7] <= 0.86300 {
            if f[3] <= 0.73600 {
                if f[4] <= 0.94900 {
                    return -0.07079
                } else {
                    return -0.10233
                }
            } else {
                if f[10] <= 7.98000 {
                    return -0.05535
                } else {
                    return 0.03096
                }
            }
        } else {
            if f[0] <= 0.74700 {
                if f[3] <= 0.73600 {
                    return -0.09583
                } else {
                    return -0.03203
                }
            } else {
                if f[9] <= 0.71400 {
                    return -0.09364
                } else {
                    return -0.10266
                }
            }
        }
    }

    private static func pacTree25(_ f: [Double]) -> Double {
        if f[0] <= 0.80600 {
            if f[3] <= 0.86600 {
                if f[3] <= 0.67500 {
                    return -0.09215
                } else {
                    return -0.04789
                }
            } else {
                if f[1] <= 0.99300 {
                    return -0.06098
                } else {
                    return 0.04764
                }
            }
        } else {
            if f[7] <= 0.89400 {
                if f[9] <= 0.80600 {
                    return -0.06137
                } else {
                    return -0.09797
                }
            } else {
                if f[9] <= 0.25700 {
                    return -0.09267
                } else {
                    return -0.10153
                }
            }
        }
    }

    private static func pacTree26(_ f: [Double]) -> Double {
        if f[7] <= 0.86300 {
            if f[3] <= 0.90400 {
                if f[0] <= 0.51200 {
                    return 0.00568
                } else {
                    return -0.08251
                }
            } else {
                if f[10] <= 7.13000 {
                    return -0.05238
                } else {
                    return 0.04285
                }
            }
        } else {
            if f[1] <= 1.08200 {
                if f[9] <= 0.25700 {
                    return -0.09094
                } else {
                    return -0.10099
                }
            } else {
                if f[3] <= 0.73600 {
                    return -0.09432
                } else {
                    return -0.04814
                }
            }
        }
    }

    private static func pacTree27(_ f: [Double]) -> Double {
        if f[0] <= 0.80600 {
            if f[3] <= 0.73600 {
                if f[4] <= 0.91000 {
                    return -0.06426
                } else {
                    return -0.09892
                }
            } else {
                if f[6] <= -0.00640 {
                    return -0.06912
                } else {
                    return 0.03472
                }
            }
        } else {
            if f[7] <= 0.89400 {
                if f[9] <= 0.80600 {
                    return -0.05514
                } else {
                    return -0.09592
                }
            } else {
                if f[9] <= 0.25700 {
                    return -0.08974
                } else {
                    return -0.10018
                }
            }
        }
    }

    private static func pacTree28(_ f: [Double]) -> Double {
        if f[0] <= 0.80600 {
            if f[3] <= 0.86600 {
                if f[3] <= 0.67500 {
                    return -0.08747
                } else {
                    return -0.03912
                }
            } else {
                if f[9] <= 0.71400 {
                    return 0.04012
                } else {
                    return -0.06791
                }
            }
        } else {
            if f[7] <= 0.89400 {
                if f[9] <= 0.80600 {
                    return -0.05175
                } else {
                    return -0.09390
                }
            } else {
                if f[9] <= 0.25700 {
                    return -0.08817
                } else {
                    return -0.09951
                }
            }
        }
    }

    private static func pacTree29(_ f: [Double]) -> Double {
        if f[0] <= 0.83600 {
            if f[3] <= 0.73600 {
                if f[4] <= 0.99100 {
                    return -0.06239
                } else {
                    return -0.09836
                }
            } else {
                if f[1] <= 1.03900 {
                    return -0.05390
                } else {
                    return 0.03848
                }
            }
        } else {
            if f[9] <= 0.71400 {
                if f[3] <= 0.97400 {
                    return -0.09465
                } else {
                    return -0.04187
                }
            } else {
                if f[3] <= -0.58500 {
                    return -0.00469
                } else {
                    return -0.09929
                }
            }
        }
    }

    private static func pacTree30(_ f: [Double]) -> Double {
        if f[7] <= 0.86300 {
            if f[0] <= 0.59200 {
                if f[5] <= 0.01010 {
                    return -0.07989
                } else {
                    return 0.06382
                }
            } else {
                if f[10] <= 4.99000 {
                    return -0.08818
                } else {
                    return -0.01654
                }
            }
        } else {
            if f[1] <= 1.08200 {
                if f[9] <= 0.71400 {
                    return -0.08658
                } else {
                    return -0.09957
                }
            } else {
                if f[3] <= 0.73600 {
                    return -0.08892
                } else {
                    return -0.03206
                }
            }
        }
    }

    private static func pacTree31(_ f: [Double]) -> Double {
        if f[0] <= 0.83600 {
            if f[3] <= 0.67500 {
                if f[4] <= 0.91000 {
                    return -0.06156
                } else {
                    return -0.09742
                }
            } else {
                if f[6] <= -0.00640 {
                    return -0.06419
                } else {
                    return 0.02695
                }
            }
        } else {
            if f[9] <= 0.71400 {
                if f[3] <= 0.97400 {
                    return -0.09225
                } else {
                    return -0.03423
                }
            } else {
                if f[3] <= -0.58500 {
                    return 0.00253
                } else {
                    return -0.09796
                }
            }
        }
    }

    private static func pacTree32(_ f: [Double]) -> Double {
        if f[7] <= 0.86300 {
            if f[1] <= 1.29700 {
                if f[1] <= 1.08200 {
                    return -0.03896
                } else {
                    return 0.04332
                }
            } else {
                if f[3] <= 0.96600 {
                    return -0.10557
                } else {
                    return 0.00050
                }
            }
        } else {
            if f[1] <= 1.05800 {
                if f[8] <= 0.61100 {
                    return -0.08414
                } else {
                    return -0.09838
                }
            } else {
                if f[0] <= 0.94200 {
                    return -0.03137
                } else {
                    return -0.08744
                }
            }
        }
    }

    private static func pacTree33(_ f: [Double]) -> Double {
        if f[0] <= 0.83600 {
            if f[3] <= 0.67500 {
                if f[4] <= 0.94900 {
                    return -0.05796
                } else {
                    return -0.09700
                }
            } else {
                if f[9] <= 0.71400 {
                    return 0.02630
                } else {
                    return -0.06374
                }
            }
        } else {
            if f[9] <= 0.71400 {
                if f[3] <= 0.96600 {
                    return -0.09082
                } else {
                    return -0.03044
                }
            } else {
                if f[3] <= -0.58500 {
                    return 0.00866
                } else {
                    return -0.09654
                }
            }
        }
    }

    private static func pacTree34(_ f: [Double]) -> Double {
        if f[7] <= 0.89400 {
            if f[0] <= 0.55700 {
                if f[5] <= 0.01220 {
                    return -0.07215
                } else {
                    return 0.07817
                }
            } else {
                if f[5] <= 0.02380 {
                    return -0.00904
                } else {
                    return -0.06871
                }
            }
        } else {
            if f[1] <= 1.05800 {
                if f[5] <= -0.02950 {
                    return -0.06054
                } else {
                    return -0.09298
                }
            } else {
                if f[0] <= 0.74700 {
                    return -0.00369
                } else {
                    return -0.07405
                }
            }
        }
    }

    private static func pacTree35(_ f: [Double]) -> Double {
        if f[0] <= 0.86300 {
            if f[3] <= 0.90400 {
                if f[1] <= 1.26200 {
                    return -0.03594
                } else {
                    return -0.09154
                }
            } else {
                if f[1] <= 0.99300 {
                    return -0.05464
                } else {
                    return 0.04673
                }
            }
        } else {
            if f[9] <= 0.71400 {
                if f[3] <= 0.96600 {
                    return -0.08980
                } else {
                    return -0.03164
                }
            } else {
                if f[3] <= -0.58500 {
                    return 0.01445
                } else {
                    return -0.09542
                }
            }
        }
    }

    private static func pacTree36(_ f: [Double]) -> Double {
        if f[0] <= 0.86300 {
            if f[3] <= 0.67500 {
                if f[4] <= 0.91000 {
                    return -0.05060
                } else {
                    return -0.09390
                }
            } else {
                if f[1] <= 1.03900 {
                    return -0.04527
                } else {
                    return 0.03314
                }
            }
        } else {
            if f[9] <= 0.71400 {
                if f[3] <= 0.96600 {
                    return -0.08837
                } else {
                    return -0.02936
                }
            } else {
                if f[3] <= -0.58500 {
                    return 0.01329
                } else {
                    return -0.09459
                }
            }
        }
    }

    private static func pacTree37(_ f: [Double]) -> Double {
        if f[7] <= 0.89400 {
            if f[0] <= 0.51200 {
                if f[5] <= 0.02160 {
                    return -0.03606
                } else {
                    return 0.13448
                }
            } else {
                if f[3] <= 0.93300 {
                    return -0.06120
                } else {
                    return -0.00030
                }
            }
        } else {
            if f[1] <= 1.05800 {
                if f[5] <= -0.02950 {
                    return -0.05056
                } else {
                    return -0.09003
                }
            } else {
                if f[0] <= 0.74700 {
                    return 0.00244
                } else {
                    return -0.06698
                }
            }
        }
    }

    private static func pacTree38(_ f: [Double]) -> Double {
        if f[0] <= 0.86300 {
            if f[6] <= -0.00640 {
                if f[10] <= 6.19000 {
                    return -0.09246
                } else {
                    return -0.01978
                }
            } else {
                if f[3] <= 0.44200 {
                    return -0.08232
                } else {
                    return 0.02500
                }
            }
        } else {
            if f[9] <= 0.80600 {
                if f[3] <= 0.97400 {
                    return -0.08452
                } else {
                    return -0.02617
                }
            } else {
                if f[8] <= 0.84600 {
                    return -0.07569
                } else {
                    return -0.09777
                }
            }
        }
    }

    private static func pacTree39(_ f: [Double]) -> Double {
        if f[7] <= 0.89400 {
            if f[8] <= 0.78400 {
                if f[10] <= 7.13000 {
                    return -0.03589
                } else {
                    return 0.03423
                }
            } else {
                if f[9] <= 0.71400 {
                    return 0.02448
                } else {
                    return -0.08791
                }
            }
        } else {
            if f[1] <= 1.05800 {
                if f[5] <= -0.02950 {
                    return -0.04368
                } else {
                    return -0.08783
                }
            } else {
                if f[0] <= 0.74700 {
                    return 0.00674
                } else {
                    return -0.06175
                }
            }
        }
    }

    private static func pacTree40(_ f: [Double]) -> Double {
        if f[0] <= 0.86300 {
            if f[1] <= 1.33700 {
                if f[1] <= 1.08200 {
                    return -0.03503
                } else {
                    return 0.03973
                }
            } else {
                if f[3] <= 0.96600 {
                    return -0.10116
                } else {
                    return -0.00950
                }
            }
        } else {
            if f[9] <= 0.71400 {
                if f[3] <= 0.96600 {
                    return -0.08261
                } else {
                    return -0.01448
                }
            } else {
                if f[8] <= 0.84600 {
                    return -0.07235
                } else {
                    return -0.09569
                }
            }
        }
    }

    private static func pacTree41(_ f: [Double]) -> Double {
        if f[0] <= 0.74700 {
            if f[3] <= 0.93300 {
                if f[1] <= 1.26200 {
                    return 0.00110
                } else {
                    return -0.09149
                }
            } else {
                if f[6] <= 0.00660 {
                    return -0.01955
                } else {
                    return 0.08289
                }
            }
        } else {
            if f[1] <= 1.05800 {
                if f[8] <= 0.61100 {
                    return -0.06146
                } else {
                    return -0.09083
                }
            } else {
                if f[2] <= 1.12500 {
                    return 0.01310
                } else {
                    return -0.06014
                }
            }
        }
    }

    private static func pacTree42(_ f: [Double]) -> Double {
        if f[7] <= 0.91700 {
            if f[8] <= -0.80900 {
                if f[6] <= 0.00910 {
                    return 0.00073
                } else {
                    return 0.10278
                }
            } else {
                if f[10] <= 4.99000 {
                    return -0.10247
                } else {
                    return 0.00565
                }
            }
        } else {
            if f[1] <= 1.08200 {
                if f[9] <= 0.25700 {
                    return -0.06522
                } else {
                    return -0.09081
                }
            } else {
                if f[3] <= 0.67500 {
                    return -0.07437
                } else {
                    return -0.00098
                }
            }
        }
    }

    private static func pacTree43(_ f: [Double]) -> Double {
        if f[0] <= 0.86300 {
            if f[3] <= 0.67500 {
                if f[4] <= 0.94900 {
                    return -0.03786
                } else {
                    return -0.09168
                }
            } else {
                if f[9] <= 0.60000 {
                    return 0.02957
                } else {
                    return -0.04949
                }
            }
        } else {
            if f[7] <= 0.96600 {
                if f[9] <= 0.80600 {
                    return -0.01108
                } else {
                    return -0.08318
                }
            } else {
                if f[8] <= 0.61100 {
                    return -0.07235
                } else {
                    return -0.09586
                }
            }
        }
    }

    private static func pacTree44(_ f: [Double]) -> Double {
        if f[0] <= 0.86300 {
            if f[1] <= 1.29700 {
                if f[1] <= 1.08200 {
                    return -0.02952
                } else {
                    return 0.04408
                }
            } else {
                if f[3] <= 0.96600 {
                    return -0.09255
                } else {
                    return 0.01064
                }
            }
        } else {
            if f[7] <= 0.96600 {
                if f[9] <= 0.80600 {
                    return -0.01008
                } else {
                    return -0.08147
                }
            } else {
                if f[8] <= 0.61100 {
                    return -0.07017
                } else {
                    return -0.09529
                }
            }
        }
    }

    private static func pacTree45(_ f: [Double]) -> Double {
        if f[8] <= 0.61100 {
            if f[3] <= 0.90400 {
                if f[5] <= 0.02610 {
                    return -0.06789
                } else {
                    return -0.01012
                }
            } else {
                if f[10] <= 7.13000 {
                    return -0.02554
                } else {
                    return 0.10322
                }
            }
        } else {
            if f[1] <= 1.08200 {
                if f[5] <= -0.02950 {
                    return 0.00377
                } else {
                    return -0.08647
                }
            } else {
                if f[3] <= 0.95300 {
                    return -0.08893
                } else {
                    return 0.00930
                }
            }
        }
    }

    private static func pacTree46(_ f: [Double]) -> Double {
        if f[8] <= 0.78400 {
            if f[3] <= 0.90400 {
                if f[5] <= 0.02610 {
                    return -0.06729
                } else {
                    return -0.01080
                }
            } else {
                if f[10] <= 7.13000 {
                    return -0.02832
                } else {
                    return 0.08206
                }
            }
        } else {
            if f[9] <= 0.71400 {
                if f[5] <= -0.02160 {
                    return 0.45838
                } else {
                    return -0.03010
                }
            } else {
                if f[0] <= 0.51200 {
                    return 0.07102
                } else {
                    return -0.08774
                }
            }
        }
    }

    private static func pacTree47(_ f: [Double]) -> Double {
        if f[0] <= 0.93400 {
            if f[6] <= -0.00980 {
                if f[5] <= 0.01770 {
                    return -0.01849
                } else {
                    return -0.08027
                }
            } else {
                if f[8] <= 0.61100 {
                    return 0.02410
                } else {
                    return -0.05486
                }
            }
        } else {
            if f[8] <= 0.61100 {
                if f[3] <= 0.96600 {
                    return -0.07192
                } else {
                    return -0.01125
                }
            } else {
                if f[5] <= -0.02160 {
                    return -0.00842
                } else {
                    return -0.09273
                }
            }
        }
    }

    private static func pacTree48(_ f: [Double]) -> Double {
        if f[0] <= 0.74700 {
            if f[1] <= 1.33700 {
                if f[6] <= -0.01890 {
                    return -0.05482
                } else {
                    return 0.03542
                }
            } else {
                if f[3] <= 0.97400 {
                    return -0.09452
                } else {
                    return 0.03801
                }
            }
        } else {
            if f[7] <= 0.95300 {
                if f[9] <= 0.71400 {
                    return -0.00180
                } else {
                    return -0.06825
                }
            } else {
                if f[8] <= 0.61100 {
                    return -0.06078
                } else {
                    return -0.09174
                }
            }
        }
    }

    private static func pacTree49(_ f: [Double]) -> Double {
        if f[0] <= 0.93400 {
            if f[3] <= 0.67500 {
                if f[4] <= 0.99100 {
                    return -0.03539
                } else {
                    return -0.09034
                }
            } else {
                if f[1] <= 1.02600 {
                    return -0.03209
                } else {
                    return 0.02993
                }
            }
        } else {
            if f[8] <= 0.61100 {
                if f[3] <= 0.96600 {
                    return -0.06794
                } else {
                    return -0.00661
                }
            } else {
                if f[5] <= -0.02160 {
                    return -0.00015
                } else {
                    return -0.09099
                }
            }
        }
    }

    private static func pacTree50(_ f: [Double]) -> Double {
        if f[8] <= 0.78400 {
            if f[3] <= 0.90400 {
                if f[5] <= 0.02610 {
                    return -0.06156
                } else {
                    return -0.00166
                }
            } else {
                if f[10] <= 7.98000 {
                    return -0.02291
                } else {
                    return 0.07833
                }
            }
        } else {
            if f[9] <= 0.71400 {
                if f[5] <= -0.02160 {
                    return 0.35799
                } else {
                    return -0.01585
                }
            } else {
                if f[0] <= 0.51200 {
                    return 0.07025
                } else {
                    return -0.08214
                }
            }
        }
    }

    private static func pacTree51(_ f: [Double]) -> Double {
        if f[0] <= 0.93400 {
            if f[3] <= 0.44200 {
                if f[2] <= 1.00000 {
                    return 0.00747
                } else {
                    return -0.08799
                }
            } else {
                if f[6] <= 0.01170 {
                    return -0.02036
                } else {
                    return 0.04089
                }
            }
        } else {
            if f[8] <= 0.61100 {
                if f[3] <= 0.96600 {
                    return -0.06413
                } else {
                    return -0.00544
                }
            } else {
                if f[5] <= -0.02160 {
                    return 0.00240
                } else {
                    return -0.08923
                }
            }
        }
    }

    private static func pacTree52(_ f: [Double]) -> Double {
        if f[8] <= 0.78400 {
            if f[10] <= 7.13000 {
                if f[8] <= -9.00000 {
                    return 0.00916
                } else {
                    return -0.08049
                }
            } else {
                if f[3] <= 0.93300 {
                    return -0.02684
                } else {
                    return 0.07635
                }
            }
        } else {
            if f[9] <= 0.71400 {
                if f[10] <= 19.41000 {
                    return -0.06032
                } else {
                    return 0.15048
                }
            } else {
                if f[0] <= 0.51200 {
                    return 0.06242
                } else {
                    return -0.07915
                }
            }
        }
    }

    private static func pacTree53(_ f: [Double]) -> Double {
        if f[1] <= 1.03900 {
            if f[7] <= 0.74200 {
                if f[8] <= -9.00000 {
                    return 0.08290
                } else {
                    return -0.01940
                }
            } else {
                if f[8] <= 0.84600 {
                    return -0.04615
                } else {
                    return -0.08341
                }
            }
        } else {
            if f[2] <= 1.16700 {
                if f[10] <= 7.13000 {
                    return -0.00976
                } else {
                    return 0.07660
                }
            } else {
                if f[1] <= 1.26200 {
                    return -0.00486
                } else {
                    return -0.07553
                }
            }
        }
    }

    private static func pacTree54(_ f: [Double]) -> Double {
        if f[8] <= 0.61100 {
            if f[3] <= 0.73600 {
                if f[7] <= 0.53300 {
                    return 0.10698
                } else {
                    return -0.06105
                }
            } else {
                if f[6] <= 0.01410 {
                    return -0.01497
                } else {
                    return 0.06662
                }
            }
        } else {
            if f[1] <= 1.08200 {
                if f[5] <= -0.02160 {
                    return 0.01319
                } else {
                    return -0.07532
                }
            } else {
                if f[3] <= 0.96600 {
                    return -0.07149
                } else {
                    return 0.02841
                }
            }
        }
    }

    private static func pacTree55(_ f: [Double]) -> Double {
        if f[0] <= 0.93400 {
            if f[1] <= 1.29700 {
                if f[1] <= 1.08200 {
                    return -0.02005
                } else {
                    return 0.04164
                }
            } else {
                if f[8] <= -9.00000 {
                    return 0.01114
                } else {
                    return -0.07491
                }
            }
        } else {
            if f[6] <= 0.01170 {
                if f[3] <= -0.66300 {
                    return 0.23109
                } else {
                    return -0.07707
                }
            } else {
                if f[5] <= -0.02160 {
                    return 0.11464
                } else {
                    return -0.05148
                }
            }
        }
    }

    private static func pacTree56(_ f: [Double]) -> Double {
        if f[8] <= 0.94800 {
            if f[3] <= 0.93300 {
                if f[5] <= 0.02380 {
                    return -0.04997
                } else {
                    return -0.00069
                }
            } else {
                if f[5] <= 0.02380 {
                    return 0.05097
                } else {
                    return -0.03352
                }
            }
        } else {
            if f[5] <= -0.02160 {
                if f[6] <= 0.02020 {
                    return -0.07731
                } else {
                    return 0.25474
                }
            } else {
                if f[0] <= 0.55700 {
                    return 0.02383
                } else {
                    return -0.09182
                }
            }
        }
    }

    private static func pacTree57(_ f: [Double]) -> Double {
        if f[6] <= -0.01890 {
            if f[5] <= 0.04150 {
                if f[7] <= 0.93200 {
                    return -0.02497
                } else {
                    return -0.07768
                }
            } else {
                if f[2] <= 1.16700 {
                    return -0.06735
                } else {
                    return -0.11150
                }
            }
        } else {
            if f[0] <= 0.62700 {
                if f[5] <= 0.00800 {
                    return -0.05297
                } else {
                    return 0.06264
                }
            } else {
                if f[5] <= 0.02610 {
                    return -0.00463
                } else {
                    return -0.05331
                }
            }
        }
    }

    private static func pacTree58(_ f: [Double]) -> Double {
        if f[8] <= 0.61100 {
            if f[10] <= 7.13000 {
                if f[8] <= -9.00000 {
                    return 0.01381
                } else {
                    return -0.07258
                }
            } else {
                if f[3] <= 0.95300 {
                    return -0.00674
                } else {
                    return 0.07967
                }
            }
        } else {
            if f[1] <= 1.08200 {
                if f[5] <= -0.02160 {
                    return 0.01463
                } else {
                    return -0.06989
                }
            } else {
                if f[1] <= 1.38700 {
                    return 0.01325
                } else {
                    return -0.10256
                }
            }
        }
    }

    private static func pacTree59(_ f: [Double]) -> Double {
        if f[7] <= 0.96600 {
            if f[8] <= -9.00000 {
                if f[4] <= 1.01900 {
                    return 0.02027
                } else {
                    return 0.12379
                }
            } else {
                if f[10] <= 4.99000 {
                    return -0.08701
                } else {
                    return 0.01200
                }
            }
        } else {
            if f[1] <= 1.08200 {
                if f[6] <= 0.02020 {
                    return -0.07853
                } else {
                    return -0.03873
                }
            } else {
                if f[10] <= 21.12000 {
                    return -0.01099
                } else {
                    return 0.22948
                }
            }
        }
    }

    private static func pacTree60(_ f: [Double]) -> Double {
        if f[8] <= 0.94800 {
            if f[3] <= 0.67500 {
                if f[4] <= 1.12900 {
                    return -0.03087
                } else {
                    return -0.08682
                }
            } else {
                if f[10] <= 7.98000 {
                    return -0.01769
                } else {
                    return 0.03464
                }
            }
        } else {
            if f[5] <= -0.02160 {
                if f[10] <= 21.12000 {
                    return -0.07574
                } else {
                    return 0.22473
                }
            } else {
                if f[0] <= 0.55700 {
                    return 0.02845
                } else {
                    return -0.08917
                }
            }
        }
    }

    private static func pacTree61(_ f: [Double]) -> Double {
        if f[6] <= -0.01890 {
            if f[5] <= 0.04150 {
                if f[7] <= 0.93200 {
                    return -0.02088
                } else {
                    return -0.07347
                }
            } else {
                if f[2] <= 1.16700 {
                    return -0.06242
                } else {
                    return -0.11046
                }
            }
        } else {
            if f[8] <= 0.61100 {
                if f[3] <= 0.44200 {
                    return -0.05719
                } else {
                    return 0.02607
                }
            } else {
                if f[5] <= -0.02160 {
                    return 0.07671
                } else {
                    return -0.04784
                }
            }
        }
    }

    private static func pacTree62(_ f: [Double]) -> Double {
        if f[1] <= 1.03900 {
            if f[0] <= 0.51200 {
                if f[5] <= 0.02160 {
                    return -0.05017
                } else {
                    return 0.10777
                }
            } else {
                if f[7] <= 0.99000 {
                    return -0.02683
                } else {
                    return -0.06695
                }
            }
        } else {
            if f[2] <= 1.12500 {
                if f[10] <= 4.99000 {
                    return -0.00890
                } else {
                    return 0.07364
                }
            } else {
                if f[3] <= -0.20100 {
                    return -0.09394
                } else {
                    return -0.00769
                }
            }
        }
    }

    private static func pacTree63(_ f: [Double]) -> Double {
        if f[6] <= -0.03120 {
            if f[5] <= 0.01410 {
                if f[1] <= 1.03900 {
                    return -0.07332
                } else {
                    return -0.00109
                }
            } else {
                if f[1] <= 0.66800 {
                    return -0.02473
                } else {
                    return -0.10079
                }
            }
        } else {
            if f[8] <= 0.61100 {
                if f[3] <= 0.44200 {
                    return -0.05369
                } else {
                    return 0.01982
                }
            } else {
                if f[7] <= 0.96600 {
                    return -0.02272
                } else {
                    return -0.07949
                }
            }
        }
    }

    private static func pacTree64(_ f: [Double]) -> Double {
        if f[8] <= 0.94800 {
            if f[10] <= 7.98000 {
                if f[8] <= -9.00000 {
                    return 0.01700
                } else {
                    return -0.05857
                }
            } else {
                if f[3] <= 0.97400 {
                    return -0.01203
                } else {
                    return 0.06780
                }
            }
        } else {
            if f[9] <= 0.80600 {
                if f[5] <= 0.00110 {
                    return 0.21355
                } else {
                    return -0.02686
                }
            } else {
                if f[0] <= 0.55700 {
                    return 0.02106
                } else {
                    return -0.08735
                }
            }
        }
    }

    private static func pacTree65(_ f: [Double]) -> Double {
        if f[6] <= -0.01890 {
            if f[5] <= 0.04150 {
                if f[7] <= 0.53300 {
                    return -0.11914
                } else {
                    return -0.02692
                }
            } else {
                if f[2] <= 1.16700 {
                    return -0.05776
                } else {
                    return -0.10785
                }
            }
        } else {
            if f[6] <= 0.05870 {
                if f[8] <= -0.80900 {
                    return 0.04790
                } else {
                    return -0.00414
                }
            } else {
                if f[1] <= 1.08200 {
                    return -0.08726
                } else {
                    return -0.02231
                }
            }
        }
    }

    private static func pacTree66(_ f: [Double]) -> Double {
        if f[0] <= 0.96400 {
            if f[1] <= 1.29700 {
                if f[1] <= 1.08200 {
                    return -0.01252
                } else {
                    return 0.03989
                }
            } else {
                if f[3] <= 0.96600 {
                    return -0.07146
                } else {
                    return 0.00154
                }
            }
        } else {
            if f[1] <= 1.56900 {
                if f[0] <= 1.41200 {
                    return -0.06319
                } else {
                    return 0.03526
                }
            } else {
                if f[7] <= 0.96600 {
                    return 0.14767
                } else {
                    return -0.06524
                }
            }
        }
    }

    private static func pacTree67(_ f: [Double]) -> Double {
        if f[2] <= 1.16700 {
            if f[1] <= 1.01600 {
                if f[4] <= 1.07800 {
                    return -0.04105
                } else {
                    return 0.03337
                }
            } else {
                if f[5] <= 0.01960 {
                    return 0.06853
                } else {
                    return -0.00038
                }
            }
        } else {
            if f[6] <= -0.03120 {
                if f[4] <= 0.53600 {
                    return 0.04914
                } else {
                    return -0.08907
                }
            } else {
                if f[0] <= 0.68800 {
                    return 0.01217
                } else {
                    return -0.03766
                }
            }
        }
    }

    private static func pacTree68(_ f: [Double]) -> Double {
        if f[8] <= 0.94800 {
            if f[10] <= 7.13000 {
                if f[8] <= -9.00000 {
                    return 0.01588
                } else {
                    return -0.06285
                }
            } else {
                if f[3] <= 0.93300 {
                    return -0.01688
                } else {
                    return 0.04412
                }
            }
        } else {
            if f[5] <= -0.02160 {
                if f[6] <= 0.02020 {
                    return -0.07114
                } else {
                    return 0.23827
                }
            } else {
                if f[10] <= 9.65000 {
                    return -0.00198
                } else {
                    return -0.08716
                }
            }
        }
    }

    private static func pacTree69(_ f: [Double]) -> Double {
        if f[6] <= -0.03120 {
            if f[5] <= 0.01410 {
                if f[7] <= 0.91700 {
                    return 0.00712
                } else {
                    return -0.06632
                }
            } else {
                if f[1] <= 0.66800 {
                    return -0.01363
                } else {
                    return -0.09492
                }
            }
        } else {
            if f[6] <= 0.05870 {
                if f[6] <= 0.01700 {
                    return -0.00751
                } else {
                    return 0.03568
                }
            } else {
                if f[1] <= 1.03900 {
                    return -0.08904
                } else {
                    return -0.02539
                }
            }
        }
    }

    private static func pacTree70(_ f: [Double]) -> Double {
        if f[0] <= 0.96400 {
            if f[1] <= 1.29700 {
                if f[1] <= 0.94100 {
                    return -0.02578
                } else {
                    return 0.02455
                }
            } else {
                if f[8] <= -9.00000 {
                    return 0.01287
                } else {
                    return -0.06198
                }
            }
        } else {
            if f[8] <= 0.78400 {
                if f[7] <= 1.03300 {
                    return -0.04666
                } else {
                    return 0.02671
                }
            } else {
                if f[5] <= -0.02160 {
                    return -0.00880
                } else {
                    return -0.09357
                }
            }
        }
    }

    private static func pacTree71(_ f: [Double]) -> Double {
        if f[2] <= 1.20000 {
            if f[1] <= 1.01600 {
                if f[4] <= 1.16700 {
                    return -0.02911
                } else {
                    return 0.06617
                }
            } else {
                if f[10] <= 4.99000 {
                    return -0.01042
                } else {
                    return 0.05244
                }
            }
        } else {
            if f[6] <= 0.04970 {
                if f[6] <= 0.01700 {
                    return -0.03503
                } else {
                    return 0.02912
                }
            } else {
                if f[9] <= 1.67800 {
                    return -0.08053
                } else {
                    return 0.13228
                }
            }
        }
    }

    private static func pacTree72(_ f: [Double]) -> Double {
        if f[8] <= 0.94800 {
            if f[3] <= 0.44200 {
                if f[2] <= 1.00000 {
                    return 0.00441
                } else {
                    return -0.06854
                }
            } else {
                if f[6] <= 0.01170 {
                    return -0.01196
                } else {
                    return 0.03303
                }
            }
        } else {
            if f[5] <= -0.02160 {
                if f[10] <= 21.12000 {
                    return -0.07096
                } else {
                    return 0.23210
                }
            } else {
                if f[5] <= 0.02380 {
                    return -0.09077
                } else {
                    return -0.02707
                }
            }
        }
    }

    private static func pacTree73(_ f: [Double]) -> Double {
        if f[8] <= 0.61100 {
            if f[10] <= 4.99000 {
                if f[8] <= -9.00000 {
                    return 0.01663
                } else {
                    return -0.07599
                }
            } else {
                if f[3] <= -0.34600 {
                    return -0.07107
                } else {
                    return 0.03532
                }
            }
        } else {
            if f[7] <= 0.96600 {
                if f[3] <= 0.93300 {
                    return -0.07012
                } else {
                    return -0.00888
                }
            } else {
                if f[3] <= 0.99800 {
                    return -0.07877
                } else {
                    return 0.03573
                }
            }
        }
    }

    private static func pacTree74(_ f: [Double]) -> Double {
        if f[6] <= -0.03120 {
            if f[5] <= 0.01410 {
                if f[1] <= 1.03900 {
                    return -0.06296
                } else {
                    return 0.00856
                }
            } else {
                if f[1] <= 0.66800 {
                    return -0.00891
                } else {
                    return -0.09168
                }
            }
        } else {
            if f[0] <= 0.51200 {
                if f[5] <= 0.02380 {
                    return -0.03462
                } else {
                    return 0.11606
                }
            } else {
                if f[5] <= 0.02380 {
                    return 0.01126
                } else {
                    return -0.03313
                }
            }
        }
    }

    private static func pacTree75(_ f: [Double]) -> Double {
        if f[7] <= 0.99000 {
            if f[8] <= -9.00000 {
                if f[7] <= 0.93200 {
                    return 0.05133
                } else {
                    return 0.29893
                }
            } else {
                if f[10] <= 4.99000 {
                    return -0.07109
                } else {
                    return 0.00962
                }
            }
        } else {
            if f[1] <= 1.08200 {
                if f[5] <= -0.02160 {
                    return 0.00665
                } else {
                    return -0.06392
                }
            } else {
                if f[10] <= 21.12000 {
                    return -0.00153
                } else {
                    return 0.21249
                }
            }
        }
    }

    private static func pacTree76(_ f: [Double]) -> Double {
        if f[2] <= 1.20000 {
            if f[1] <= 1.01600 {
                if f[4] <= 1.16700 {
                    return -0.02577
                } else {
                    return 0.05702
                }
            } else {
                if f[5] <= 0.01960 {
                    return 0.05338
                } else {
                    return -0.00147
                }
            }
        } else {
            if f[6] <= 0.04970 {
                if f[6] <= 0.01700 {
                    return -0.03075
                } else {
                    return 0.02448
                }
            } else {
                if f[9] <= 1.67800 {
                    return -0.07872
                } else {
                    return 0.12572
                }
            }
        }
    }

    private static func pacTree77(_ f: [Double]) -> Double {
        if f[8] <= 0.96400 {
            if f[3] <= 0.90400 {
                if f[5] <= 0.02610 {
                    return -0.04318
                } else {
                    return 0.03055
                }
            } else {
                if f[5] <= 0.02610 {
                    return 0.03311
                } else {
                    return -0.02789
                }
            }
        } else {
            if f[5] <= -0.02160 {
                if f[6] <= 0.02020 {
                    return -0.06803
                } else {
                    return 0.21885
                }
            } else {
                if f[10] <= 11.76000 {
                    return -0.01105
                } else {
                    return -0.09261
                }
            }
        }
    }

    private static func pacTree78(_ f: [Double]) -> Double {
        if f[6] <= -0.01890 {
            if f[5] <= 0.04150 {
                if f[7] <= 0.53300 {
                    return -0.11589
                } else {
                    return -0.01413
                }
            } else {
                if f[2] <= 1.16700 {
                    return -0.05002
                } else {
                    return -0.10298
                }
            }
        } else {
            if f[0] <= 0.51200 {
                if f[5] <= 0.02380 {
                    return -0.02864
                } else {
                    return 0.11365
                }
            } else {
                if f[1] <= 1.08200 {
                    return -0.02095
                } else {
                    return 0.01454
                }
            }
        }
    }

    private static func pacTree79(_ f: [Double]) -> Double {
        if f[6] <= 0.05870 {
            if f[6] <= 0.01700 {
                if f[10] <= 4.99000 {
                    return -0.03988
                } else {
                    return 0.01175
                }
            } else {
                if f[8] <= -0.26600 {
                    return 0.06970
                } else {
                    return -0.01836
                }
            }
        } else {
            if f[1] <= 1.08200 {
                if f[5] <= 0.05120 {
                    return -0.09150
                } else {
                    return -0.01361
                }
            } else {
                if f[3] <= 0.44200 {
                    return -0.07568
                } else {
                    return 0.03907
                }
            }
        }
    }

    private static func pacTree80(_ f: [Double]) -> Double {
        if f[8] <= 0.94800 {
            if f[2] <= 1.00000 {
                if f[1] <= 1.01600 {
                    return -0.01040
                } else {
                    return 0.03953
                }
            } else {
                if f[3] <= -0.20100 {
                    return -0.07521
                } else {
                    return -0.00487
                }
            }
        } else {
            if f[9] <= 0.80600 {
                if f[3] <= 0.99700 {
                    return -0.00298
                } else {
                    return 0.21065
                }
            } else {
                if f[5] <= 0.02610 {
                    return -0.08596
                } else {
                    return -0.01016
                }
            }
        }
    }

    private static func pacTree81(_ f: [Double]) -> Double {
        if f[0] <= 0.98400 {
            if f[1] <= 1.29700 {
                if f[3] <= 0.99600 {
                    return 0.01518
                } else {
                    return -0.04840
                }
            } else {
                if f[3] <= 0.96600 {
                    return -0.06324
                } else {
                    return 0.01096
                }
            }
        } else {
            if f[7] <= 1.03300 {
                if f[1] <= 1.56900 {
                    return -0.06810
                } else {
                    return 0.03787
                }
            } else {
                if f[9] <= -0.34600 {
                    return 0.15321
                } else {
                    return -0.04836
                }
            }
        }
    }

    private static func pacTree82(_ f: [Double]) -> Double {
        if f[6] <= -0.03120 {
            if f[5] <= 0.01410 {
                if f[7] <= 0.91700 {
                    return 0.01394
                } else {
                    return -0.05669
                }
            } else {
                if f[1] <= 0.66800 {
                    return -0.00109
                } else {
                    return -0.08661
                }
            }
        } else {
            if f[5] <= -0.03910 {
                if f[9] <= 1.31900 {
                    return -0.09047
                } else {
                    return 0.02925
                }
            } else {
                if f[5] <= -0.02950 {
                    return 0.20517
                } else {
                    return 0.00250
                }
            }
        }
    }

    private static func pacTree83(_ f: [Double]) -> Double {
        if f[8] <= 0.61100 {
            if f[3] <= -0.20100 {
                if f[5] <= 0.00340 {
                    return -0.07456
                } else {
                    return 0.08177
                }
            } else {
                if f[6] <= 0.01170 {
                    return -0.00752
                } else {
                    return 0.03328
                }
            }
        } else {
            if f[0] <= 0.96400 {
                if f[8] <= 0.98500 {
                    return -0.01076
                } else {
                    return -0.09618
                }
            } else {
                if f[9] <= 1.67800 {
                    return -0.07629
                } else {
                    return 0.04959
                }
            }
        }
    }

    private static func pacTree84(_ f: [Double]) -> Double {
        if f[6] <= 0.05870 {
            if f[1] <= 1.29700 {
                if f[1] <= 1.11300 {
                    return -0.00450
                } else {
                    return 0.03356
                }
            } else {
                if f[3] <= 0.96600 {
                    return -0.05924
                } else {
                    return 0.00452
                }
            }
        } else {
            if f[1] <= 1.08200 {
                if f[5] <= 0.05120 {
                    return -0.08974
                } else {
                    return -0.01477
                }
            } else {
                if f[5] <= -0.02950 {
                    return -0.09275
                } else {
                    return 0.02168
                }
            }
        }
    }

    private static func pacTree85(_ f: [Double]) -> Double {
        if f[4] <= 1.07800 {
            if f[5] <= -0.02160 {
                if f[3] <= 0.98800 {
                    return 0.00135
                } else {
                    return 0.41072
                }
            } else {
                if f[10] <= 7.13000 {
                    return -0.03148
                } else {
                    return 0.00194
                }
            }
        } else {
            if f[3] <= 0.73600 {
                if f[4] <= 1.21900 {
                    return -0.02480
                } else {
                    return -0.07902
                }
            } else {
                if f[6] <= 0.00180 {
                    return -0.01419
                } else {
                    return 0.06765
                }
            }
        }
    }

    private static func pacTree86(_ f: [Double]) -> Double {
        if f[6] <= 0.05870 {
            if f[6] <= 0.01700 {
                if f[10] <= 4.99000 {
                    return -0.03535
                } else {
                    return 0.01156
                }
            } else {
                if f[8] <= -0.53100 {
                    return 0.06572
                } else {
                    return -0.01148
                }
            }
        } else {
            if f[7] <= 1.18300 {
                if f[1] <= 1.02600 {
                    return -0.08944
                } else {
                    return -0.02029
                }
            } else {
                return 0.17436
            }
        }
    }

    private static func pacTree87(_ f: [Double]) -> Double {
        if f[8] <= 0.96400 {
            if f[2] <= 1.00000 {
                if f[1] <= 0.92400 {
                    return -0.02324
                } else {
                    return 0.02976
                }
            } else {
                if f[3] <= -0.20100 {
                    return -0.07021
                } else {
                    return -0.00462
                }
            }
        } else {
            if f[5] <= -0.02160 {
                if f[6] <= 0.02020 {
                    return -0.06325
                } else {
                    return 0.17278
                }
            } else {
                if f[10] <= 11.76000 {
                    return -0.00122
                } else {
                    return -0.08909
                }
            }
        }
    }

    private static func pacTree88(_ f: [Double]) -> Double {
        if f[0] <= 0.98400 {
            if f[8] <= -0.80900 {
                if f[7] <= 0.99900 {
                    return 0.06001
                } else {
                    return -0.02545
                }
            } else {
                if f[10] <= 3.51000 {
                    return -0.07469
                } else {
                    return 0.00509
                }
            }
        } else {
            if f[7] <= 1.03300 {
                if f[3] <= -0.48100 {
                    return 0.13850
                } else {
                    return -0.06011
                }
            } else {
                if f[9] <= -0.34600 {
                    return 0.12005
                } else {
                    return -0.04457
                }
            }
        }
    }

    private static func pacTree89(_ f: [Double]) -> Double {
        if f[6] <= -0.05700 {
            if f[3] <= -0.05100 {
                if f[5] <= -0.03910 {
                    return 0.13811
                } else {
                    return -0.06378
                }
            } else {
                if f[7] <= 1.00500 {
                    return -0.09346
                } else {
                    return 0.04289
                }
            }
        } else {
            if f[4] <= 1.07800 {
                if f[5] <= -0.02160 {
                    return 0.09763
                } else {
                    return -0.01076
                }
            } else {
                if f[3] <= 0.73600 {
                    return -0.06331
                } else {
                    return 0.03807
                }
            }
        }
    }

    private static func pacTree90(_ f: [Double]) -> Double {
        if f[8] <= 0.61100 {
            if f[1] <= 0.92400 {
                if f[3] <= 0.96600 {
                    return 0.01131
                } else {
                    return -0.05182
                }
            } else {
                if f[3] <= 0.97400 {
                    return -0.00469
                } else {
                    return 0.04539
                }
            }
        } else {
            if f[9] <= 1.18200 {
                if f[9] <= 0.71400 {
                    return 0.00490
                } else {
                    return -0.05353
                }
            } else {
                if f[10] <= 7.98000 {
                    return -0.05129
                } else {
                    return 0.05464
                }
            }
        }
    }

    private static func pacTree91(_ f: [Double]) -> Double {
        if f[6] <= 0.05870 {
            if f[1] <= 1.29700 {
                if f[1] <= 1.11300 {
                    return -0.00312
                } else {
                    return 0.02948
                }
            } else {
                if f[3] <= 0.96600 {
                    return -0.05573
                } else {
                    return 0.00271
                }
            }
        } else {
            if f[1] <= 1.08200 {
                if f[3] <= 0.93300 {
                    return -0.04397
                } else {
                    return -0.10473
                }
            } else {
                if f[5] <= -0.02950 {
                    return -0.09090
                } else {
                    return 0.02254
                }
            }
        }
    }

    private static func pacTree92(_ f: [Double]) -> Double {
        if f[2] <= 1.20000 {
            if f[8] <= -0.80900 {
                if f[7] <= 0.96600 {
                    return 0.06320
                } else {
                    return -0.01263
                }
            } else {
                if f[10] <= 3.51000 {
                    return -0.08203
                } else {
                    return 0.01312
                }
            }
        } else {
            if f[6] <= 0.04970 {
                if f[1] <= 1.26200 {
                    return 0.00076
                } else {
                    return -0.05166
                }
            } else {
                if f[9] <= 1.67800 {
                    return -0.07272
                } else {
                    return 0.12552
                }
            }
        }
    }

    private static func pacTree93(_ f: [Double]) -> Double {
        if f[4] <= 0.39500 {
            if f[8] <= -0.11100 {
                if f[1] <= 1.38700 {
                    return -0.10463
                } else {
                    return -0.00565
                }
            } else {
                if f[10] <= 9.65000 {
                    return 0.14370
                } else {
                    return -0.06687
                }
            }
        } else {
            if f[8] <= 0.94800 {
                if f[3] <= 0.99700 {
                    return 0.00596
                } else {
                    return -0.06031
                }
            } else {
                if f[9] <= 0.80600 {
                    return 0.07296
                } else {
                    return -0.06783
                }
            }
        }
    }

    private static func pacTree94(_ f: [Double]) -> Double {
        if f[6] <= -0.05700 {
            if f[3] <= -0.05100 {
                if f[5] <= -0.03910 {
                    return 0.11834
                } else {
                    return -0.06219
                }
            } else {
                if f[7] <= 1.00500 {
                    return -0.09172
                } else {
                    return 0.04118
                }
            }
        } else {
            if f[5] <= -0.03910 {
                if f[9] <= 1.31900 {
                    return -0.08719
                } else {
                    return 0.02857
                }
            } else {
                if f[5] <= -0.02950 {
                    return 0.13484
                } else {
                    return 0.00100
                }
            }
        }
    }

    private static func pacTree95(_ f: [Double]) -> Double {
        if f[0] <= 0.74700 {
            if f[1] <= 1.33700 {
                if f[3] <= 0.99400 {
                    return 0.02359
                } else {
                    return -0.04460
                }
            } else {
                if f[3] <= 0.97400 {
                    return -0.06679
                } else {
                    return 0.04560
                }
            }
        } else {
            if f[10] <= 22.65000 {
                if f[10] <= 21.12000 {
                    return -0.00986
                } else {
                    return 0.13697
                }
            } else {
                if f[0] <= 1.41200 {
                    return -0.06968
                } else {
                    return 0.19610
                }
            }
        }
    }

    private static func pacTree96(_ f: [Double]) -> Double {
        if f[4] <= 0.91000 {
            if f[5] <= 0.02870 {
                if f[0] <= 0.44100 {
                    return -0.10450
                } else {
                    return -0.01839
                }
            } else {
                if f[0] <= 0.62700 {
                    return 0.15519
                } else {
                    return -0.08368
                }
            }
        } else {
            if f[3] <= 0.73600 {
                if f[4] <= 1.21900 {
                    return -0.01414
                } else {
                    return -0.07336
                }
            } else {
                if f[5] <= 0.02380 {
                    return 0.02966
                } else {
                    return -0.01132
                }
            }
        }
    }

    private static func pacTree97(_ f: [Double]) -> Double {
        if f[0] <= 0.98400 {
            if f[8] <= -0.80900 {
                if f[0] <= 0.44100 {
                    return -0.05618
                } else {
                    return 0.03953
                }
            } else {
                if f[10] <= 4.99000 {
                    return -0.05784
                } else {
                    return 0.00694
                }
            }
        } else {
            if f[7] <= 1.03300 {
                if f[1] <= 1.56900 {
                    return -0.06137
                } else {
                    return 0.05481
                }
            } else {
                if f[8] <= -0.53100 {
                    return 0.11626
                } else {
                    return -0.03226
                }
            }
        }
    }

    private static func pacTree98(_ f: [Double]) -> Double {
        if f[8] <= 0.78400 {
            if f[3] <= -0.34600 {
                if f[5] <= 0.01410 {
                    return -0.07186
                } else {
                    return 0.23862
                }
            } else {
                if f[5] <= 0.01770 {
                    return 0.02490
                } else {
                    return -0.00715
                }
            }
        } else {
            if f[9] <= 0.71400 {
                if f[10] <= 19.41000 {
                    return -0.03243
                } else {
                    return 0.15127
                }
            } else {
                if f[9] <= 1.18200 {
                    return -0.06205
                } else {
                    return 0.00474
                }
            }
        }
    }

    private static func pacTree99(_ f: [Double]) -> Double {
        if f[4] <= 1.04400 {
            if f[10] <= 8.78000 {
                if f[3] <= -0.58500 {
                    return 0.15118
                } else {
                    return -0.02733
                }
            } else {
                if f[5] <= 0.02610 {
                    return -0.00676
                } else {
                    return 0.06195
                }
            }
        } else {
            if f[3] <= 0.73600 {
                if f[4] <= 1.05900 {
                    return 0.08848
                } else {
                    return -0.05942
                }
            } else {
                if f[5] <= 0.02380 {
                    return 0.05372
                } else {
                    return -0.00621
                }
            }
        }
    }

    private static func pacTree100(_ f: [Double]) -> Double {
        if f[6] <= -0.02440 {
            if f[4] <= 0.53600 {
                if f[7] <= 0.95300 {
                    return 0.38685
                } else {
                    return -0.06621
                }
            } else {
                if f[5] <= 0.04150 {
                    return -0.02645
                } else {
                    return -0.09097
                }
            }
        } else {
            if f[0] <= 0.51200 {
                if f[5] <= 0.02380 {
                    return -0.03504
                } else {
                    return 0.09437
                }
            } else {
                if f[7] <= 0.82300 {
                    return -0.01473
                } else {
                    return 0.01754
                }
            }
        }
    }

    private static func pacTree101(_ f: [Double]) -> Double {
        if f[2] <= 1.20000 {
            if f[1] <= 0.92400 {
                if f[4] <= 1.16700 {
                    return -0.03398
                } else {
                    return 0.08549
                }
            } else {
                if f[7] <= 0.82300 {
                    return 0.00229
                } else {
                    return 0.04372
                }
            }
        } else {
            if f[6] <= 0.04970 {
                if f[8] <= 0.78400 {
                    return -0.00123
                } else {
                    return -0.06228
                }
            } else {
                if f[9] <= 1.67800 {
                    return -0.06997
                } else {
                    return 0.11183
                }
            }
        }
    }

    private static func pacTree102(_ f: [Double]) -> Double {
        if f[7] <= 0.99900 {
            if f[8] <= -9.00000 {
                if f[7] <= 0.93200 {
                    return 0.03397
                } else {
                    return 0.19152
                }
            } else {
                if f[10] <= 3.51000 {
                    return -0.06707
                } else {
                    return 0.00488
                }
            }
        } else {
            if f[1] <= 1.18200 {
                if f[9] <= 1.67800 {
                    return -0.04273
                } else {
                    return 0.15525
                }
            } else {
                if f[1] <= 1.56900 {
                    return 0.08171
                } else {
                    return -0.07125
                }
            }
        }
    }

    private static func pacTree103(_ f: [Double]) -> Double {
        if f[4] <= 0.39500 {
            if f[8] <= -0.11100 {
                if f[1] <= 1.38700 {
                    return -0.10274
                } else {
                    return -0.00537
                }
            } else {
                if f[10] <= 9.65000 {
                    return 0.12963
                } else {
                    return -0.06385
                }
            }
        } else {
            if f[0] <= 0.74700 {
                if f[1] <= 1.33700 {
                    return 0.01853
                } else {
                    return -0.03746
                }
            } else {
                if f[5] <= -0.01580 {
                    return 0.05017
                } else {
                    return -0.01553
                }
            }
        }
    }

    private static func pacTree104(_ f: [Double]) -> Double {
        if f[6] <= 0.04970 {
            if f[6] <= 0.01700 {
                if f[10] <= 4.99000 {
                    return -0.02949
                } else {
                    return 0.00966
                }
            } else {
                if f[8] <= -0.40500 {
                    return 0.05804
                } else {
                    return -0.01185
                }
            }
        } else {
            if f[3] <= 0.96600 {
                if f[5] <= 0.00340 {
                    return -0.07227
                } else {
                    return 0.01708
                }
            } else {
                if f[1] <= 1.26200 {
                    return -0.10249
                } else {
                    return 0.07586
                }
            }
        }
    }

    private static func pacTree105(_ f: [Double]) -> Double {
        if f[8] <= 0.96400 {
            if f[4] <= 0.91000 {
                if f[10] <= 22.65000 {
                    return -0.00740
                } else {
                    return -0.06503
                }
            } else {
                if f[5] <= 0.02610 {
                    return 0.02105
                } else {
                    return -0.01166
                }
            }
        } else {
            if f[5] <= -0.02160 {
                if f[10] <= 21.12000 {
                    return -0.06329
                } else {
                    return 0.18606
                }
            } else {
                if f[0] <= 0.68800 {
                    return 0.02934
                } else {
                    return -0.08148
                }
            }
        }
    }

    private static func pacTree106(_ f: [Double]) -> Double {
        if f[6] <= -0.05700 {
            if f[3] <= -0.05100 {
                if f[2] <= 1.28600 {
                    return 0.10709
                } else {
                    return -0.05969
                }
            } else {
                if f[7] <= 1.00500 {
                    return -0.08910
                } else {
                    return 0.04148
                }
            }
        } else {
            if f[5] <= -0.03910 {
                if f[7] <= 1.03300 {
                    return -0.08470
                } else {
                    return 0.02951
                }
            } else {
                if f[5] <= -0.02950 {
                    return 0.10406
                } else {
                    return 0.00098
                }
            }
        }
    }

    private static func pacTree107(_ f: [Double]) -> Double {
        if f[0] <= 0.98400 {
            if f[1] <= 1.44300 {
                if f[3] <= -0.34600 {
                    return -0.05156
                } else {
                    return 0.00905
                }
            } else {
                if f[0] <= 0.96400 {
                    return -0.04769
                } else {
                    return 0.13838
                }
            }
        } else {
            if f[0] <= 1.41200 {
                if f[3] <= -0.48100 {
                    return 0.19046
                } else {
                    return -0.04662
                }
            } else {
                if f[7] <= 1.06500 {
                    return -0.03242
                } else {
                    return 0.11943
                }
            }
        }
    }

    private static func pacTree108(_ f: [Double]) -> Double {
        if f[2] <= 3.00000 {
            if f[3] <= 0.99600 {
                if f[3] <= 0.97400 {
                    return -0.00465
                } else {
                    return 0.01922
                }
            } else {
                if f[5] <= -0.02160 {
                    return 0.11726
                } else {
                    return -0.05114
                }
            }
        } else {
            if f[3] <= 0.99100 {
                if f[6] <= 0.03120 {
                    return -0.09895
                } else {
                    return -0.03809
                }
            } else {
                if f[6] <= 0.00910 {
                    return -0.01252
                } else {
                    return 0.29632
                }
            }
        }
    }

    private static func pacTree109(_ f: [Double]) -> Double {
        if f[8] <= 0.61100 {
            if f[1] <= 0.89600 {
                if f[1] <= 0.78000 {
                    return 0.01312
                } else {
                    return -0.06361
                }
            } else {
                if f[3] <= 0.97400 {
                    return -0.00220
                } else {
                    return 0.03554
                }
            }
        } else {
            if f[3] <= 0.93300 {
                if f[9] <= 1.67800 {
                    return -0.07413
                } else {
                    return 0.00934
                }
            } else {
                if f[1] <= 1.08200 {
                    return -0.02756
                } else {
                    return 0.02605
                }
            }
        }
    }

    private static func pacTree110(_ f: [Double]) -> Double {
        if f[4] <= 0.39500 {
            if f[8] <= -0.11100 {
                if f[3] <= -0.48100 {
                    return -0.01184
                } else {
                    return -0.10172
                }
            } else {
                if f[10] <= 9.65000 {
                    return 0.11929
                } else {
                    return -0.05983
                }
            }
        } else {
            if f[0] <= 0.74700 {
                if f[5] <= 0.06910 {
                    return 0.01380
                } else {
                    return -0.09143
                }
            } else {
                if f[7] <= 0.99900 {
                    return 0.00090
                } else {
                    return -0.03894
                }
            }
        }
    }

    private static func pacTree111(_ f: [Double]) -> Double {
        if f[4] <= 1.07800 {
            if f[5] <= -0.01580 {
                if f[3] <= 0.98800 {
                    return 0.00772
                } else {
                    return 0.19718
                }
            } else {
                if f[10] <= 4.99000 {
                    return -0.02840
                } else {
                    return 0.00097
                }
            }
        } else {
            if f[6] <= -0.00980 {
                if f[5] <= 0.04150 {
                    return -0.01456
                } else {
                    return -0.08584
                }
            } else {
                if f[3] <= -0.20100 {
                    return -0.09344
                } else {
                    return 0.03719
                }
            }
        }
    }

    private static func pacTree112(_ f: [Double]) -> Double {
        if f[10] <= 22.65000 {
            if f[10] <= 7.98000 {
                if f[8] <= -9.00000 {
                    return 0.01178
                } else {
                    return -0.03209
                }
            } else {
                if f[1] <= 1.29700 {
                    return 0.02701
                } else {
                    return -0.05106
                }
            }
        } else {
            if f[5] <= 0.03560 {
                if f[3] <= 0.90400 {
                    return -0.09153
                } else {
                    return -0.00954
                }
            } else {
                if f[7] <= 0.99900 {
                    return 0.03512
                } else {
                    return 0.37787
                }
            }
        }
    }

    private static func pacTree113(_ f: [Double]) -> Double {
        if f[6] <= 0.04230 {
            if f[6] <= 0.01700 {
                if f[10] <= 4.99000 {
                    return -0.02561
                } else {
                    return 0.00863
                }
            } else {
                if f[4] <= 1.00000 {
                    return -0.00803
                } else {
                    return 0.05645
                }
            }
        } else {
            if f[1] <= 1.14700 {
                if f[3] <= 0.99400 {
                    return -0.03482
                } else {
                    return -0.10915
                }
            } else {
                if f[5] <= 0.00800 {
                    return -0.04766
                } else {
                    return 0.05978
                }
            }
        }
    }

    private static func pacTree114(_ f: [Double]) -> Double {
        if f[8] <= 0.61100 {
            if f[1] <= 0.92400 {
                if f[4] <= 0.62500 {
                    return 0.13289
                } else {
                    return -0.02650
                }
            } else {
                if f[3] <= 0.97400 {
                    return -0.00193
                } else {
                    return 0.03627
                }
            }
        } else {
            if f[9] <= 1.18200 {
                if f[7] <= 0.62700 {
                    return -0.10252
                } else {
                    return -0.02123
                }
            } else {
                if f[0] <= 0.51200 {
                    return 0.16182
                } else {
                    return 0.00080
                }
            }
        }
    }

    private static func pacTree115(_ f: [Double]) -> Double {
        if f[8] <= 0.96400 {
            if f[2] <= 1.00000 {
                if f[1] <= 1.01600 {
                    return -0.01055
                } else {
                    return 0.02906
                }
            } else {
                if f[3] <= -0.20100 {
                    return -0.05971
                } else {
                    return -0.00336
                }
            }
        } else {
            if f[5] <= -0.02160 {
                if f[10] <= 21.12000 {
                    return -0.06427
                } else {
                    return 0.16068
                }
            } else {
                if f[10] <= 10.65000 {
                    return 0.03091
                } else {
                    return -0.08007
                }
            }
        }
    }

    private static func pacTree116(_ f: [Double]) -> Double {
        if f[2] <= 3.00000 {
            if f[3] <= 0.99600 {
                if f[8] <= 0.84600 {
                    return 0.00737
                } else {
                    return -0.03013
                }
            } else {
                if f[5] <= 0.00340 {
                    return 0.06854
                } else {
                    return -0.04995
                }
            }
        } else {
            if f[3] <= 0.99100 {
                if f[7] <= 0.66900 {
                    return -0.11809
                } else {
                    return -0.05765
                }
            } else {
                if f[5] <= -0.02950 {
                    return 0.26661
                } else {
                    return -0.02411
                }
            }
        }
    }

    private static func pacTree117(_ f: [Double]) -> Double {
        if f[6] <= 0.05870 {
            if f[10] <= 22.65000 {
                if f[1] <= 1.29700 {
                    return 0.01217
                } else {
                    return -0.02931
                }
            } else {
                if f[0] <= 0.66000 {
                    return 0.01527
                } else {
                    return -0.06356
                }
            }
        } else {
            if f[1] <= 1.08200 {
                if f[3] <= 0.93300 {
                    return -0.03362
                } else {
                    return -0.10060
                }
            } else {
                if f[10] <= 8.78000 {
                    return -0.02842
                } else {
                    return 0.07239
                }
            }
        }
    }

    private static func pacTree118(_ f: [Double]) -> Double {
        if f[4] <= 0.39500 {
            if f[8] <= -0.11100 {
                if f[3] <= -0.48100 {
                    return -0.00859
                } else {
                    return -0.10008
                }
            } else {
                if f[10] <= 9.65000 {
                    return 0.10307
                } else {
                    return -0.05641
                }
            }
        } else {
            if f[4] <= 0.53600 {
                if f[7] <= 0.66900 {
                    return 0.16466
                } else {
                    return -0.03155
                }
            } else {
                if f[6] <= -0.02440 {
                    return -0.03344
                } else {
                    return 0.00301
                }
            }
        }
    }

    private static func pacTree119(_ f: [Double]) -> Double {
        if f[2] <= 1.20000 {
            if f[7] <= 0.82300 {
                if f[8] <= -9.00000 {
                    return 0.03593
                } else {
                    return -0.01347
                }
            } else {
                if f[3] <= 0.90400 {
                    return -0.01894
                } else {
                    return 0.05321
                }
            }
        } else {
            if f[5] <= 0.06910 {
                if f[2] <= 1.40000 {
                    return -0.03356
                } else {
                    return 0.00214
                }
            } else {
                if f[3] <= 0.44200 {
                    return -0.00899
                } else {
                    return -0.09273
                }
            }
        }
    }

    private static func pacTree120(_ f: [Double]) -> Double {
        if f[0] <= 0.74700 {
            if f[1] <= 1.22100 {
                if f[1] <= 1.11300 {
                    return 0.00047
                } else {
                    return 0.05861
                }
            } else {
                if f[8] <= -9.00000 {
                    return 0.05653
                } else {
                    return -0.03950
                }
            }
        } else {
            if f[5] <= -0.01580 {
                if f[3] <= 0.99100 {
                    return -0.00935
                } else {
                    return 0.17551
                }
            } else {
                if f[7] <= 0.99000 {
                    return -0.00463
                } else {
                    return -0.04627
                }
            }
        }
    }

    private static func pacTree121(_ f: [Double]) -> Double {
        if f[4] <= 1.07800 {
            if f[5] <= 0.01770 {
                if f[0] <= 0.44100 {
                    return -0.11078
                } else {
                    return 0.01525
                }
            } else {
                if f[3] <= 0.73600 {
                    return 0.08629
                } else {
                    return -0.02911
                }
            }
        } else {
            if f[3] <= 0.73600 {
                if f[0] <= 0.71700 {
                    return -0.08234
                } else {
                    return -0.01916
                }
            } else {
                if f[5] <= 0.02610 {
                    return 0.04680
                } else {
                    return -0.00657
                }
            }
        }
    }

    private static func pacTree122(_ f: [Double]) -> Double {
        if f[6] <= 0.04230 {
            if f[6] <= 0.01700 {
                if f[10] <= 4.99000 {
                    return -0.02431
                } else {
                    return 0.00880
                }
            } else {
                if f[5] <= 0.01220 {
                    return -0.02320
                } else {
                    return 0.04105
                }
            }
        } else {
            if f[1] <= 1.14700 {
                if f[3] <= 0.99400 {
                    return -0.03006
                } else {
                    return -0.10567
                }
            } else {
                if f[5] <= 0.01010 {
                    return -0.03958
                } else {
                    return 0.05588
                }
            }
        }
    }

    private static func pacTree123(_ f: [Double]) -> Double {
        if f[8] <= 0.94800 {
            if f[3] <= 0.99700 {
                if f[4] <= 0.91000 {
                    return -0.01162
                } else {
                    return 0.00947
                }
            } else {
                if f[10] <= 12.90000 {
                    return -0.07540
                } else {
                    return 0.03815
                }
            }
        } else {
            if f[9] <= 0.80600 {
                if f[2] <= 1.28600 {
                    return 0.09878
                } else {
                    return -0.02819
                }
            } else {
                if f[5] <= 0.02610 {
                    return -0.07423
                } else {
                    return 0.02281
                }
            }
        }
    }

    private static func pacTree124(_ f: [Double]) -> Double {
        if f[0] <= 0.74700 {
            if f[5] <= 0.06910 {
                if f[8] <= -9.00000 {
                    return 0.03689
                } else {
                    return 0.00034
                }
            } else {
                if f[8] <= 0.49300 {
                    return -0.09445
                } else {
                    return -0.00887
                }
            }
        } else {
            if f[5] <= -0.01580 {
                if f[3] <= 0.99100 {
                    return -0.00821
                } else {
                    return 0.15437
                }
            } else {
                if f[7] <= 0.99000 {
                    return -0.00456
                } else {
                    return -0.04434
                }
            }
        }
    }

    private static func pacTree125(_ f: [Double]) -> Double {
        if f[2] <= 3.00000 {
            if f[6] <= 0.04230 {
                if f[5] <= 0.01770 {
                    return 0.01518
                } else {
                    return -0.00459
                }
            } else {
                if f[3] <= 0.99400 {
                    return -0.00977
                } else {
                    return -0.10520
                }
            }
        } else {
            if f[3] <= 0.99100 {
                if f[6] <= 0.03120 {
                    return -0.09574
                } else {
                    return -0.02938
                }
            } else {
                if f[5] <= -0.02950 {
                    return 0.18720
                } else {
                    return -0.02323
                }
            }
        }
    }

    private static func pacTree126(_ f: [Double]) -> Double {
        if f[1] <= 1.08200 {
            if f[3] <= -0.48100 {
                if f[5] <= -0.01100 {
                    return -0.03151
                } else {
                    return 0.41285
                }
            } else {
                if f[10] <= 13.99000 {
                    return -0.00002
                } else {
                    return -0.03688
                }
            }
        } else {
            if f[3] <= -0.34600 {
                if f[5] <= 0.01410 {
                    return -0.08048
                } else {
                    return 0.08923
                }
            } else {
                if f[5] <= 0.01590 {
                    return 0.04604
                } else {
                    return -0.00592
                }
            }
        }
    }

    private static func pacTree127(_ f: [Double]) -> Double {
        if f[4] <= 0.39500 {
            if f[8] <= -0.11100 {
                if f[3] <= -0.48100 {
                    return -0.01261
                } else {
                    return -0.09845
                }
            } else {
                if f[10] <= 9.65000 {
                    return 0.09310
                } else {
                    return -0.05379
                }
            }
        } else {
            if f[0] <= 0.74700 {
                if f[1] <= 1.44300 {
                    return 0.01296
                } else {
                    return -0.04759
                }
            } else {
                if f[9] <= 0.25700 {
                    return 0.00553
                } else {
                    return -0.02486
                }
            }
        }
    }

    private static func pacTree128(_ f: [Double]) -> Double {
        if f[6] <= -0.05700 {
            if f[3] <= -0.05100 {
                if f[5] <= -0.03910 {
                    return 0.11648
                } else {
                    return -0.05774
                }
            } else {
                if f[7] <= 1.00500 {
                    return -0.08570
                } else {
                    return 0.05319
                }
            }
        } else {
            if f[5] <= -0.03910 {
                if f[9] <= 1.31900 {
                    return -0.08137
                } else {
                    return 0.03740
                }
            } else {
                if f[5] <= -0.01580 {
                    return 0.05252
                } else {
                    return -0.00005
                }
            }
        }
    }

    private static func pacTree129(_ f: [Double]) -> Double {
        if f[2] <= 3.00000 {
            if f[4] <= 1.12900 {
                if f[10] <= 8.78000 {
                    return -0.01417
                } else {
                    return 0.00805
                }
            } else {
                if f[5] <= -0.02160 {
                    return -0.07376
                } else {
                    return 0.02715
                }
            }
        } else {
            if f[3] <= 0.99100 {
                if f[5] <= 0.00580 {
                    return -0.11213
                } else {
                    return -0.04675
                }
            } else {
                if f[5] <= -0.02950 {
                    return 0.15647
                } else {
                    return -0.02224
                }
            }
        }
    }

    private static func pacTree130(_ f: [Double]) -> Double {
        if f[6] <= 0.05870 {
            if f[5] <= -0.01580 {
                if f[3] <= 0.99100 {
                    return -0.00631
                } else {
                    return 0.27770
                }
            } else {
                if f[4] <= 1.12900 {
                    return -0.00608
                } else {
                    return 0.02309
                }
            }
        } else {
            if f[7] <= 1.18300 {
                if f[1] <= 1.02600 {
                    return -0.07898
                } else {
                    return -0.00365
                }
            } else {
                return 0.18670
            }
        }
    }

    private static func pacTree131(_ f: [Double]) -> Double {
        if f[8] <= 0.84600 {
            if f[9] <= 0.87200 {
                if f[1] <= 0.92400 {
                    return -0.02458
                } else {
                    return 0.00521
                }
            } else {
                if f[10] <= 7.98000 {
                    return -0.01724
                } else {
                    return 0.07127
                }
            }
        } else {
            if f[9] <= 0.80600 {
                if f[10] <= 17.92000 {
                    return -0.02772
                } else {
                    return 0.10503
                }
            } else {
                if f[10] <= 9.65000 {
                    return 0.02486
                } else {
                    return -0.06368
                }
            }
        }
    }

    private static func pacTree132(_ f: [Double]) -> Double {
        if f[4] <= 0.39500 {
            if f[8] <= -0.11100 {
                if f[5] <= -0.00420 {
                    return -0.01123
                } else {
                    return -0.09729
                }
            } else {
                if f[10] <= 9.65000 {
                    return 0.08487
                } else {
                    return -0.05195
                }
            }
        } else {
            if f[4] <= 0.53600 {
                if f[7] <= 0.66900 {
                    return 0.13609
                } else {
                    return -0.03030
                }
            } else {
                if f[6] <= -0.02440 {
                    return -0.03049
                } else {
                    return 0.00261
                }
            }
        }
    }

    private static func pacTree133(_ f: [Double]) -> Double {
        if f[2] <= 1.20000 {
            if f[7] <= 0.82300 {
                if f[3] <= 0.73600 {
                    return 0.06402
                } else {
                    return -0.01006
                }
            } else {
                if f[0] <= 0.93400 {
                    return 0.04531
                } else {
                    return -0.02630
                }
            }
        } else {
            if f[6] <= 0.04970 {
                if f[1] <= 1.26200 {
                    return 0.00237
                } else {
                    return -0.04059
                }
            } else {
                if f[9] <= 1.67800 {
                    return -0.06133
                } else {
                    return 0.11074
                }
            }
        }
    }

    private static func pacTree134(_ f: [Double]) -> Double {
        if f[8] <= 0.61100 {
            if f[7] <= 0.82300 {
                if f[0] <= 0.51200 {
                    return 0.03295
                } else {
                    return -0.01294
                }
            } else {
                if f[3] <= 0.96600 {
                    return -0.00838
                } else {
                    return 0.05462
                }
            }
        } else {
            if f[3] <= 0.93300 {
                if f[9] <= 1.67800 {
                    return -0.06971
                } else {
                    return 0.01078
                }
            } else {
                if f[0] <= 0.51200 {
                    return 0.12831
                } else {
                    return -0.00927
                }
            }
        }
    }

    private static func pacTree135(_ f: [Double]) -> Double {
        if f[1] <= 1.08200 {
            if f[3] <= -0.48100 {
                if f[5] <= 0.01590 {
                    return 0.00695
                } else {
                    return 0.39800
                }
            } else {
                if f[7] <= 0.99900 {
                    return -0.00102
                } else {
                    return -0.04213
                }
            }
        } else {
            if f[3] <= -0.34600 {
                if f[5] <= 0.01410 {
                    return -0.07886
                } else {
                    return 0.08223
                }
            } else {
                if f[5] <= 0.01590 {
                    return 0.04184
                } else {
                    return -0.00568
                }
            }
        }
    }

    private static func pacTree136(_ f: [Double]) -> Double {
        if f[1] <= 1.44300 {
            if f[1] <= 1.11300 {
                if f[3] <= -0.48100 {
                    return 0.10338
                } else {
                    return -0.00733
                }
            } else {
                if f[3] <= -0.34600 {
                    return -0.07536
                } else {
                    return 0.02067
                }
            }
        } else {
            if f[0] <= 0.96400 {
                if f[3] <= 0.82700 {
                    return 0.04132
                } else {
                    return -0.05690
                }
            } else {
                if f[2] <= 1.33300 {
                    return 0.09644
                } else {
                    return -0.05499
                }
            }
        }
    }

    private static func pacTree137(_ f: [Double]) -> Double {
        if f[4] <= 0.39500 {
            if f[8] <= -0.11100 {
                if f[3] <= -0.48100 {
                    return -0.00991
                } else {
                    return -0.09636
                }
            } else {
                if f[1] <= 1.03900 {
                    return 0.08279
                } else {
                    return -0.05186
                }
            }
        } else {
            if f[3] <= 0.99700 {
                if f[8] <= 0.94800 {
                    return 0.00383
                } else {
                    return -0.04278
                }
            } else {
                if f[10] <= 15.27000 {
                    return -0.06773
                } else {
                    return 0.03010
                }
            }
        }
    }

    private static func pacTree138(_ f: [Double]) -> Double {
        if f[2] <= 3.00000 {
            if f[3] <= 0.99600 {
                if f[1] <= 1.44300 {
                    return 0.00542
                } else {
                    return -0.02785
                }
            } else {
                if f[10] <= 4.99000 {
                    return -0.07931
                } else {
                    return 0.00191
                }
            }
        } else {
            if f[3] <= 0.99100 {
                if f[6] <= 0.03120 {
                    return -0.09244
                } else {
                    return -0.01941
                }
            } else {
                if f[5] <= -0.02950 {
                    return 0.12408
                } else {
                    return -0.02120
                }
            }
        }
    }

    private static func pacTree139(_ f: [Double]) -> Double {
        if f[10] <= 22.65000 {
            if f[7] <= 0.99900 {
                if f[8] <= -0.80900 {
                    return 0.03434
                } else {
                    return -0.00059
                }
            } else {
                if f[0] <= 0.44100 {
                    return -0.10354
                } else {
                    return -0.00753
                }
            }
        } else {
            if f[5] <= 0.03560 {
                if f[3] <= 0.90400 {
                    return -0.08668
                } else {
                    return -0.00630
                }
            } else {
                if f[7] <= 0.99900 {
                    return 0.03510
                } else {
                    return 0.30952
                }
            }
        }
    }

    private static func pacTree140(_ f: [Double]) -> Double {
        if f[4] <= 1.95100 {
            if f[4] <= 1.07800 {
                if f[10] <= 8.78000 {
                    return -0.01692
                } else {
                    return 0.00837
                }
            } else {
                if f[8] <= -0.53100 {
                    return 0.03889
                } else {
                    return -0.00647
                }
            }
        } else {
            if f[0] <= 1.03600 {
                if f[8] <= -0.63000 {
                    return -0.04244
                } else {
                    return -0.09247
                }
            } else {
                return 0.04119
            }
        }
    }

    private static func pacTree141(_ f: [Double]) -> Double {
        if f[9] <= 1.18200 {
            if f[9] <= 0.45200 {
                if f[1] <= 0.94100 {
                    return -0.02093
                } else {
                    return 0.01126
                }
            } else {
                if f[4] <= 1.28400 {
                    return -0.01523
                } else {
                    return -0.11662
                }
            }
        } else {
            if f[1] <= 0.78000 {
                if f[0] <= 0.71700 {
                    return 0.21297
                } else {
                    return 0.01746
                }
            } else {
                if f[10] <= 7.98000 {
                    return -0.03946
                } else {
                    return 0.04765
                }
            }
        }
    }

    private static func pacTree142(_ f: [Double]) -> Double {
        if f[6] <= -0.05700 {
            if f[3] <= -0.05100 {
                if f[5] <= -0.03910 {
                    return 0.10869
                } else {
                    return -0.05558
                }
            } else {
                if f[7] <= 1.00500 {
                    return -0.08270
                } else {
                    return 0.05762
                }
            }
        } else {
            if f[5] <= -0.03910 {
                if f[7] <= 1.03300 {
                    return -0.07851
                } else {
                    return 0.03863
                }
            } else {
                if f[5] <= -0.01580 {
                    return 0.04631
                } else {
                    return -0.00019
                }
            }
        }
    }

    private static func pacTree143(_ f: [Double]) -> Double {
        if f[0] <= 0.74700 {
            if f[1] <= 0.78000 {
                if f[3] <= 0.86600 {
                    return -0.05488
                } else {
                    return 0.06802
                }
            } else {
                if f[1] <= 0.89600 {
                    return -0.06487
                } else {
                    return 0.00823
                }
            }
        } else {
            if f[5] <= -0.01580 {
                if f[10] <= 21.12000 {
                    return 0.00206
                } else {
                    return 0.19160
                }
            } else {
                if f[10] <= 3.51000 {
                    return -0.03521
                } else {
                    return 0.00036
                }
            }
        }
    }

    private static func pacTree144(_ f: [Double]) -> Double {
        if f[10] <= 22.65000 {
            if f[5] <= 0.05120 {
                if f[6] <= 0.05870 {
                    return 0.00760
                } else {
                    return -0.03423
                }
            } else {
                if f[6] <= -0.00080 {
                    return -0.08525
                } else {
                    return -0.00968
                }
            }
        } else {
            if f[5] <= 0.03560 {
                if f[3] <= 0.90400 {
                    return -0.08360
                } else {
                    return -0.00656
                }
            } else {
                if f[9] <= -0.34600 {
                    return 0.15400
                } else {
                    return 0.00576
                }
            }
        }
    }

    private static func pacTree145(_ f: [Double]) -> Double {
        if f[8] <= 0.84600 {
            if f[7] <= 0.82300 {
                if f[0] <= 0.51200 {
                    return 0.02737
                } else {
                    return -0.01249
                }
            } else {
                if f[3] <= 0.98800 {
                    return 0.00111
                } else {
                    return 0.06107
                }
            }
        } else {
            if f[9] <= 0.80600 {
                if f[2] <= 1.16700 {
                    return 0.08396
                } else {
                    return -0.04603
                }
            } else {
                if f[10] <= 9.65000 {
                    return 0.02564
                } else {
                    return -0.06103
                }
            }
        }
    }

    private static func pacTree146(_ f: [Double]) -> Double {
        if f[2] <= 3.00000 {
            if f[0] <= 1.41200 {
                if f[0] <= 0.98400 {
                    return 0.00306
                } else {
                    return -0.03334
                }
            } else {
                if f[3] <= 0.98500 {
                    return 0.11966
                } else {
                    return -0.07671
                }
            }
        } else {
            if f[3] <= 0.99100 {
                if f[5] <= 0.00580 {
                    return -0.11036
                } else {
                    return -0.03755
                }
            } else {
                if f[5] <= -0.02950 {
                    return 0.10286
                } else {
                    return -0.02176
                }
            }
        }
    }

    private static func pacTree147(_ f: [Double]) -> Double {
        if f[3] <= 0.99700 {
            if f[4] <= 0.91000 {
                if f[3] <= 0.78800 {
                    return 0.02439
                } else {
                    return -0.02632
                }
            } else {
                if f[6] <= -0.01890 {
                    return -0.02599
                } else {
                    return 0.01056
                }
            }
        } else {
            if f[10] <= 16.60000 {
                if f[8] <= -9.00000 {
                    return 0.04448
                } else {
                    return -0.06970
                }
            } else {
                if f[10] <= 22.65000 {
                    return 0.11287
                } else {
                    return -0.08329
                }
            }
        }
    }

    private static func pacTree148(_ f: [Double]) -> Double {
        if f[4] <= 0.39500 {
            if f[8] <= -0.11100 {
                if f[5] <= -0.00420 {
                    return -0.00755
                } else {
                    return -0.09408
                }
            } else {
                if f[1] <= 1.03900 {
                    return 0.07792
                } else {
                    return -0.04944
                }
            }
        } else {
            if f[1] <= 1.08200 {
                if f[10] <= 13.99000 {
                    return 0.00401
                } else {
                    return -0.03319
                }
            } else {
                if f[3] <= -0.34600 {
                    return -0.06482
                } else {
                    return 0.01218
                }
            }
        }
    }

    private static func pacTree149(_ f: [Double]) -> Double {
        if f[0] <= 0.74700 {
            if f[7] <= 0.66900 {
                if f[8] <= -0.53100 {
                    return 0.03105
                } else {
                    return -0.03009
                }
            } else {
                if f[5] <= 0.03180 {
                    return 0.04095
                } else {
                    return -0.04553
                }
            }
        } else {
            if f[7] <= 0.99900 {
                if f[7] <= 0.82300 {
                    return -0.01989
                } else {
                    return 0.02000
                }
            } else {
                if f[7] <= 1.03300 {
                    return -0.05388
                } else {
                    return 0.01931
                }
            }
        }
    }

    private static func pacTree150(_ f: [Double]) -> Double {
        if f[9] <= 1.18200 {
            if f[9] <= 0.45200 {
                if f[9] <= -0.84000 {
                    return -0.00781
                } else {
                    return 0.01714
                }
            } else {
                if f[4] <= 1.28400 {
                    return -0.01404
                } else {
                    return -0.11237
                }
            }
        } else {
            if f[10] <= 7.98000 {
                if f[1] <= 0.53800 {
                    return 0.16271
                } else {
                    return -0.03590
                }
            } else {
                if f[6] <= 0.00910 {
                    return 0.11391
                } else {
                    return -0.00826
                }
            }
        }
    }

    private static func pacTree151(_ f: [Double]) -> Double {
        if f[0] <= 0.44100 {
            if f[5] <= 0.02610 {
                if f[3] <= 0.98800 {
                    return -0.10390
                } else {
                    return 0.07268
                }
            } else {
                if f[7] <= 0.96600 {
                    return 0.10272
                } else {
                    return -0.09519
                }
            }
        } else {
            if f[0] <= 0.51200 {
                if f[5] <= 0.02160 {
                    return -0.01491
                } else {
                    return 0.07791
                }
            } else {
                if f[5] <= 0.01770 {
                    return 0.01307
                } else {
                    return -0.01625
                }
            }
        }
    }

    private static func pacTree152(_ f: [Double]) -> Double {
        if f[2] <= 3.57100 {
            if f[3] <= 0.99600 {
                if f[8] <= 0.84600 {
                    return 0.00469
                } else {
                    return -0.02259
                }
            } else {
                if f[10] <= 4.99000 {
                    return -0.07197
                } else {
                    return 0.00064
                }
            }
        } else {
            if f[5] <= -0.02950 {
                if f[6] <= 0.03630 {
                    return 0.08898
                } else {
                    return 0.01019
                }
            } else {
                if f[6] <= -0.01400 {
                    return -0.02410
                } else {
                    return -0.09896
                }
            }
        }
    }

    private static func pacTree153(_ f: [Double]) -> Double {
        if f[6] <= 0.04230 {
            if f[6] <= 0.02020 {
                if f[9] <= -0.84000 {
                    return -0.02082
                } else {
                    return 0.00766
                }
            } else {
                if f[8] <= -0.26600 {
                    return 0.04592
                } else {
                    return -0.01037
                }
            }
        } else {
            if f[3] <= 0.99400 {
                if f[3] <= 0.98800 {
                    return -0.01502
                } else {
                    return 0.09522
                }
            } else {
                if f[1] <= 1.18200 {
                    return -0.10227
                } else {
                    return -0.01166
                }
            }
        }
    }

    private static func pacTree154(_ f: [Double]) -> Double {
        if f[10] <= 22.65000 {
            if f[10] <= 7.98000 {
                if f[8] <= -9.00000 {
                    return 0.00828
                } else {
                    return -0.02491
                }
            } else {
                if f[0] <= 0.66000 {
                    return -0.02193
                } else {
                    return 0.02564
                }
            }
        } else {
            if f[5] <= 0.03560 {
                if f[3] <= 0.98500 {
                    return -0.05900
                } else {
                    return 0.02067
                }
            } else {
                if f[7] <= 0.99900 {
                    return 0.02557
                } else {
                    return 0.22608
                }
            }
        }
    }

    private static func pacTree155(_ f: [Double]) -> Double {
        if f[0] <= 0.74700 {
            if f[1] <= 1.22100 {
                if f[1] <= 1.14700 {
                    return 0.00360
                } else {
                    return 0.05738
                }
            } else {
                if f[8] <= -9.00000 {
                    return 0.04306
                } else {
                    return -0.03594
                }
            }
        } else {
            if f[9] <= 0.25700 {
                if f[10] <= 8.78000 {
                    return -0.01359
                } else {
                    return 0.03952
                }
            } else {
                if f[4] <= 1.04400 {
                    return -0.03436
                } else {
                    return 0.01202
                }
            }
        }
    }

    private static func pacTree156(_ f: [Double]) -> Double {
        if f[2] <= 1.20000 {
            if f[7] <= 0.82300 {
                if f[3] <= 0.63000 {
                    return 0.06988
                } else {
                    return -0.00821
                }
            } else {
                if f[0] <= 0.94900 {
                    return 0.03259
                } else {
                    return -0.03721
                }
            }
        } else {
            if f[2] <= 1.40000 {
                if f[4] <= 1.21900 {
                    return -0.04459
                } else {
                    return 0.07644
                }
            } else {
                if f[5] <= 0.06910 {
                    return 0.00406
                } else {
                    return -0.08942
                }
            }
        }
    }

    private static func pacTree157(_ f: [Double]) -> Double {
        if f[9] <= 1.18200 {
            if f[1] <= 0.92400 {
                if f[3] <= 0.96600 {
                    return 0.01940
                } else {
                    return -0.04816
                }
            } else {
                if f[0] <= 0.44100 {
                    return -0.05018
                } else {
                    return 0.00605
                }
            }
        } else {
            if f[1] <= 0.92400 {
                if f[7] <= 0.70400 {
                    return 0.20099
                } else {
                    return 0.00979
                }
            } else {
                if f[7] <= 0.53300 {
                    return 0.11063
                } else {
                    return -0.00846
                }
            }
        }
    }

    private static func pacTree158(_ f: [Double]) -> Double {
        if f[4] <= 1.95100 {
            if f[4] <= 1.16700 {
                if f[5] <= 0.01770 {
                    return 0.00757
                } else {
                    return -0.01253
                }
            } else {
                if f[6] <= 0.01170 {
                    return -0.02088
                } else {
                    return 0.05603
                }
            }
        } else {
            if f[0] <= 1.06900 {
                if f[8] <= -0.63000 {
                    return -0.03964
                } else {
                    return -0.09082
                }
            } else {
                return 0.04780
            }
        }
    }

    private static func pacTree159(_ f: [Double]) -> Double {
        if f[6] <= 0.04230 {
            if f[1] <= 1.26200 {
                if f[0] <= 0.74700 {
                    return 0.01666
                } else {
                    return -0.00413
                }
            } else {
                if f[7] <= 0.78200 {
                    return -0.03373
                } else {
                    return 0.01486
                }
            }
        } else {
            if f[1] <= 1.14700 {
                if f[1] <= 0.78000 {
                    return 0.03738
                } else {
                    return -0.04754
                }
            } else {
                if f[4] <= 1.00800 {
                    return -0.02445
                } else {
                    return 0.06482
                }
            }
        }
    }

    private static func pacTree160(_ f: [Double]) -> Double {
        if f[6] <= -0.05700 {
            if f[4] <= 0.96500 {
                if f[0] <= 0.71700 {
                    return 0.08201
                } else {
                    return -0.03100
                }
            } else {
                if f[5] <= -0.06340 {
                    return 0.02713
                } else {
                    return -0.09257
                }
            }
        } else {
            if f[5] <= -0.03910 {
                if f[1] <= 0.96500 {
                    return 0.01107
                } else {
                    return -0.08330
                }
            } else {
                if f[5] <= -0.01580 {
                    return 0.03553
                } else {
                    return 0.00009
                }
            }
        }
    }

    private static func pacTree161(_ f: [Double]) -> Double {
        if f[4] <= 0.39500 {
            if f[8] <= -0.11100 {
                if f[1] <= 1.33700 {
                    return -0.09150
                } else {
                    return -0.00315
                }
            } else {
                if f[10] <= 9.65000 {
                    return 0.07254
                } else {
                    return -0.04842
                }
            }
        } else {
            if f[4] <= 0.53600 {
                if f[10] <= 15.27000 {
                    return 0.08763
                } else {
                    return -0.06819
                }
            } else {
                if f[6] <= -0.02440 {
                    return -0.02559
                } else {
                    return 0.00199
                }
            }
        }
    }

    private static func pacTree162(_ f: [Double]) -> Double {
        if f[8] <= 0.96400 {
            if f[4] <= 0.91000 {
                if f[3] <= 0.78800 {
                    return 0.02032
                } else {
                    return -0.02503
                }
            } else {
                if f[5] <= 0.02610 {
                    return 0.01295
                } else {
                    return -0.00806
                }
            }
        } else {
            if f[4] <= 0.94900 {
                if f[0] <= 0.80600 {
                    return 0.11668
                } else {
                    return -0.01366
                }
            } else {
                if f[10] <= 10.65000 {
                    return 0.03625
                } else {
                    return -0.07779
                }
            }
        }
    }

    private static func pacTree163(_ f: [Double]) -> Double {
        if f[7] <= 0.99900 {
            if f[8] <= -0.80900 {
                if f[4] <= 1.01900 {
                    return -0.00053
                } else {
                    return 0.05875
                }
            } else {
                if f[9] <= -1.25400 {
                    return -0.06317
                } else {
                    return 0.00219
                }
            }
        } else {
            if f[0] <= 0.44100 {
                return -0.10152
            } else {
                if f[0] <= 0.74700 {
                    return 0.04869
                } else {
                    return -0.02874
                }
            }
        }
    }

    private static func pacTree164(_ f: [Double]) -> Double {
        if f[2] <= 3.57100 {
            if f[6] <= 0.04230 {
                if f[7] <= 0.99900 {
                    return 0.00641
                } else {
                    return -0.01390
                }
            } else {
                if f[3] <= 0.99400 {
                    return -0.00592
                } else {
                    return -0.09855
                }
            }
        } else {
            if f[5] <= -0.02950 {
                if f[6] <= 0.03630 {
                    return 0.07878
                } else {
                    return 0.01381
                }
            } else {
                if f[6] <= -0.01400 {
                    return -0.02109
                } else {
                    return -0.09723
                }
            }
        }
    }

    private static func pacTree165(_ f: [Double]) -> Double {
        if f[0] <= 1.41200 {
            if f[0] <= 0.98400 {
                if f[8] <= 0.98500 {
                    return 0.00220
                } else {
                    return -0.08780
                }
            } else {
                if f[3] <= -0.48100 {
                    return 0.16552
                } else {
                    return -0.03363
                }
            }
        } else {
            if f[3] <= 0.98500 {
                if f[4] <= 0.91000 {
                    return -0.02764
                } else {
                    return 0.14445
                }
            } else {
                return -0.07452
            }
        }
    }

    private static func pacTree166(_ f: [Double]) -> Double {
        if f[9] <= 1.18200 {
            if f[1] <= 0.89600 {
                if f[1] <= 0.78000 {
                    return 0.00586
                } else {
                    return -0.05221
                }
            } else {
                if f[3] <= 0.97400 {
                    return -0.00783
                } else {
                    return 0.01742
                }
            }
        } else {
            if f[10] <= 7.98000 {
                if f[0] <= 0.62700 {
                    return 0.04877
                } else {
                    return -0.04643
                }
            } else {
                if f[5] <= 0.02160 {
                    return 0.00933
                } else {
                    return 0.12390
                }
            }
        }
    }

    private static func pacTree167(_ f: [Double]) -> Double {
        if f[4] <= 1.95100 {
            if f[5] <= -0.03910 {
                if f[4] <= 0.76500 {
                    return 0.05835
                } else {
                    return -0.07094
                }
            } else {
                if f[4] <= 1.16700 {
                    return -0.00199
                } else {
                    return 0.02146
                }
            }
        } else {
            if f[0] <= 1.06900 {
                if f[7] <= 0.62700 {
                    return -0.01933
                } else {
                    return -0.07588
                }
            } else {
                return 0.03991
            }
        }
    }

    private static func pacTree168(_ f: [Double]) -> Double {
        if f[2] <= 1.00000 {
            if f[1] <= 1.01600 {
                if f[10] <= 12.90000 {
                    return 0.00501
                } else {
                    return -0.03871
                }
            } else {
                if f[10] <= 8.78000 {
                    return -0.00362
                } else {
                    return 0.04496
                }
            }
        } else {
            if f[2] <= 1.07700 {
                if f[3] <= 0.99600 {
                    return -0.09044
                } else {
                    return 0.16910
                }
            } else {
                if f[5] <= 0.00800 {
                    return -0.02165
                } else {
                    return 0.00475
                }
            }
        }
    }

    private static func pacTree169(_ f: [Double]) -> Double {
        if f[2] <= 0.66700 {
            if f[3] <= 0.90400 {
                if f[0] <= 0.77800 {
                    return 0.06879
                } else {
                    return -0.03286
                }
            } else {
                if f[0] <= 0.86300 {
                    return -0.14574
                } else {
                    return 0.01174
                }
            }
        } else {
            if f[2] <= 1.00000 {
                if f[1] <= 1.01600 {
                    return -0.01046
                } else {
                    return 0.02484
                }
            } else {
                if f[2] <= 1.10000 {
                    return -0.02940
                } else {
                    return 0.00008
                }
            }
        }
    }

    private static func pacTree170(_ f: [Double]) -> Double {
        if f[4] <= 0.39500 {
            if f[8] <= -0.11100 {
                if f[3] <= -0.48100 {
                    return -0.00114
                } else {
                    return -0.09076
                }
            } else {
                if f[1] <= 1.03900 {
                    return 0.06940
                } else {
                    return -0.04862
                }
            }
        } else {
            if f[7] <= 1.18300 {
                if f[5] <= 0.05120 {
                    return 0.00145
                } else {
                    return -0.03308
                }
            } else {
                if f[2] <= 1.66700 {
                    return 0.11606
                } else {
                    return -0.05907
                }
            }
        }
    }

    private static func pacTree171(_ f: [Double]) -> Double {
        if f[2] <= 3.57100 {
            if f[0] <= 0.74700 {
                if f[1] <= 0.78000 {
                    return 0.03857
                } else {
                    return 0.00184
                }
            } else {
                if f[4] <= 1.51300 {
                    return -0.00741
                } else {
                    return 0.06191
                }
            }
        } else {
            if f[5] <= -0.02950 {
                if f[6] <= 0.03630 {
                    return 0.07568
                } else {
                    return 0.01510
                }
            } else {
                if f[8] <= -0.26600 {
                    return -0.09645
                } else {
                    return -0.02091
                }
            }
        }
    }

    private static func pacTree172(_ f: [Double]) -> Double {
        if f[4] <= 1.95100 {
            if f[5] <= -0.03910 {
                if f[4] <= 0.76500 {
                    return 0.05089
                } else {
                    return -0.06857
                }
            } else {
                if f[4] <= 1.16700 {
                    return -0.00171
                } else {
                    return 0.01891
                }
            }
        } else {
            if f[0] <= 1.15900 {
                if f[7] <= 0.62700 {
                    return -0.01655
                } else {
                    return -0.07458
                }
            } else {
                return 0.04331
            }
        }
    }

    private static func pacTree173(_ f: [Double]) -> Double {
        if f[2] <= 0.66700 {
            if f[3] <= 0.90400 {
                if f[1] <= 0.94100 {
                    return 0.12179
                } else {
                    return -0.00454
                }
            } else {
                if f[0] <= 0.86300 {
                    return -0.13672
                } else {
                    return 0.01139
                }
            }
        } else {
            if f[10] <= 4.99000 {
                if f[8] <= -9.00000 {
                    return 0.00654
                } else {
                    return -0.04131
                }
            } else {
                if f[1] <= 0.78000 {
                    return 0.05641
                } else {
                    return 0.00183
                }
            }
        }
    }

    private static func pacTree174(_ f: [Double]) -> Double {
        if f[8] <= 0.61100 {
            if f[7] <= 1.00000 {
                if f[9] <= -0.84000 {
                    return -0.01171
                } else {
                    return 0.01190
                }
            } else {
                if f[9] <= 0.92200 {
                    return 0.02590
                } else {
                    return 0.30806
                }
            }
        } else {
            if f[4] <= 0.91000 {
                if f[8] <= 0.97600 {
                    return -0.05767
                } else {
                    return 0.05896
                }
            } else {
                if f[4] <= 1.28400 {
                    return 0.00555
                } else {
                    return -0.08522
                }
            }
        }
    }

    private static func pacTree175(_ f: [Double]) -> Double {
        if f[10] <= 22.65000 {
            if f[2] <= 2.00000 {
                if f[2] <= 1.52600 {
                    return 0.00174
                } else {
                    return 0.03308
                }
            } else {
                if f[3] <= 0.90400 {
                    return -0.06531
                } else {
                    return 0.00239
                }
            }
        } else {
            if f[5] <= 0.03560 {
                if f[3] <= 0.90400 {
                    return -0.07714
                } else {
                    return -0.00397
                }
            } else {
                if f[9] <= -0.34600 {
                    return 0.13166
                } else {
                    return 0.00372
                }
            }
        }
    }

    private static func pacTree176(_ f: [Double]) -> Double {
        if f[9] <= 1.31900 {
            if f[1] <= 0.89600 {
                if f[3] <= 0.97400 {
                    return 0.00576
                } else {
                    return -0.04397
                }
            } else {
                if f[3] <= 0.97400 {
                    return -0.00733
                } else {
                    return 0.01649
                }
            }
        } else {
            if f[1] <= 0.99800 {
                if f[2] <= 1.10000 {
                    return 0.02264
                } else {
                    return 0.15338
                }
            } else {
                if f[6] <= 0.04970 {
                    return -0.01765
                } else {
                    return 0.11162
                }
            }
        }
    }

    private static func pacTree177(_ f: [Double]) -> Double {
        if f[8] <= 0.84600 {
            if f[9] <= 0.87200 {
                if f[9] <= 0.45200 {
                    return 0.00258
                } else {
                    return -0.02395
                }
            } else {
                if f[1] <= 0.95500 {
                    return 0.08737
                } else {
                    return 0.00975
                }
            }
        } else {
            if f[9] <= 0.80600 {
                if f[5] <= -0.02160 {
                    return 0.15630
                } else {
                    return 0.01420
                }
            } else {
                if f[10] <= 9.65000 {
                    return 0.02646
                } else {
                    return -0.05783
                }
            }
        }
    }

    private static func pacTree178(_ f: [Double]) -> Double {
        if f[3] <= 0.99700 {
            if f[10] <= 16.60000 {
                if f[7] <= 0.99900 {
                    return 0.01011
                } else {
                    return -0.01608
                }
            } else {
                if f[4] <= 0.62500 {
                    return -0.08639
                } else {
                    return -0.00270
                }
            }
        } else {
            if f[10] <= 8.78000 {
                if f[1] <= 1.33700 {
                    return -0.08407
                } else {
                    return 0.06801
                }
            } else {
                if f[10] <= 22.65000 {
                    return 0.03903
                } else {
                    return -0.07461
                }
            }
        }
    }

    private static func pacTree179(_ f: [Double]) -> Double {
        if f[7] <= 0.82300 {
            if f[3] <= 0.73600 {
                if f[3] <= -0.34600 {
                    return -0.03927
                } else {
                    return 0.08316
                }
            } else {
                if f[5] <= 0.01770 {
                    return 0.01060
                } else {
                    return -0.02108
                }
            }
        } else {
            if f[1] <= 1.03900 {
                if f[3] <= -0.58500 {
                    return 0.17366
                } else {
                    return -0.01384
                }
            } else {
                if f[0] <= 0.44100 {
                    return -0.09958
                } else {
                    return 0.03510
                }
            }
        }
    }

    private static func pacTree180(_ f: [Double]) -> Double {
        if f[0] <= 0.74700 {
            if f[7] <= 0.66900 {
                if f[3] <= 0.63000 {
                    return 0.09789
                } else {
                    return -0.01328
                }
            } else {
                if f[9] <= -0.84000 {
                    return -0.01489
                } else {
                    return 0.05159
                }
            }
        } else {
            if f[5] <= -0.01580 {
                if f[10] <= 21.12000 {
                    return 0.00279
                } else {
                    return 0.16532
                }
            } else {
                if f[10] <= 3.51000 {
                    return -0.02818
                } else {
                    return -0.00082
                }
            }
        }
    }

    private static func pacTree181(_ f: [Double]) -> Double {
        if f[8] <= -0.80900 {
            if f[5] <= 0.00580 {
                if f[7] <= 1.00000 {
                    return -0.03957
                } else {
                    return 0.12108
                }
            } else {
                if f[0] <= 0.44100 {
                    return -0.03695
                } else {
                    return 0.03291
                }
            }
        } else {
            if f[9] <= -1.25400 {
                if f[4] <= 0.76500 {
                    return 0.03128
                } else {
                    return -0.07483
                }
            } else {
                if f[1] <= 0.78000 {
                    return 0.03986
                } else {
                    return -0.00286
                }
            }
        }
    }

    private static func pacTree182(_ f: [Double]) -> Double {
        if f[8] <= 0.61100 {
            if f[7] <= 0.82300 {
                if f[4] <= 0.53600 {
                    return 0.05553
                } else {
                    return -0.00733
                }
            } else {
                if f[3] <= 0.90400 {
                    return -0.01316
                } else {
                    return 0.03483
                }
            }
        } else {
            if f[4] <= 0.91000 {
                if f[8] <= 0.97600 {
                    return -0.05459
                } else {
                    return 0.05404
                }
            } else {
                if f[4] <= 1.28400 {
                    return 0.00378
                } else {
                    return -0.08063
                }
            }
        }
    }

    private static func pacTree183(_ f: [Double]) -> Double {
        if f[0] <= 0.71700 {
            if f[5] <= 0.00800 {
                if f[0] <= 0.51200 {
                    return -0.08682
                } else {
                    return 0.00418
                }
            } else {
                if f[8] <= -9.00000 {
                    return 0.04896
                } else {
                    return 0.00036
                }
            }
        } else {
            if f[10] <= 22.65000 {
                if f[10] <= 21.12000 {
                    return -0.00348
                } else {
                    return 0.07146
                }
            } else {
                if f[5] <= 0.01410 {
                    return 0.00337
                } else {
                    return -0.07699
                }
            }
        }
    }

    private static func pacTree184(_ f: [Double]) -> Double {
        if f[6] <= 0.04230 {
            if f[1] <= 1.26200 {
                if f[0] <= 0.74700 {
                    return 0.01467
                } else {
                    return -0.00320
                }
            } else {
                if f[0] <= 0.93400 {
                    return -0.02369
                } else {
                    return 0.03960
                }
            }
        } else {
            if f[3] <= 0.99400 {
                if f[3] <= 0.98800 {
                    return -0.01390
                } else {
                    return 0.07896
                }
            } else {
                if f[1] <= 1.18200 {
                    return -0.09717
                } else {
                    return -0.00661
                }
            }
        }
    }

    private static func pacTree185(_ f: [Double]) -> Double {
        if f[2] <= 1.20000 {
            if f[7] <= 0.82300 {
                if f[5] <= 0.00110 {
                    return 0.04045
                } else {
                    return -0.00918
                }
            } else {
                if f[9] <= 0.45200 {
                    return 0.03644
                } else {
                    return -0.01419
                }
            }
        } else {
            if f[5] <= 0.06910 {
                if f[2] <= 1.50000 {
                    return -0.02376
                } else {
                    return 0.00684
                }
            } else {
                if f[4] <= 2.56600 {
                    return -0.08803
                } else {
                    return -0.00116
                }
            }
        }
    }

    private static func pacTree186(_ f: [Double]) -> Double {
        if f[6] <= -0.05700 {
            if f[4] <= 0.96500 {
                if f[9] <= 0.45200 {
                    return 0.05314
                } else {
                    return -0.06051
                }
            } else {
                if f[5] <= -0.06340 {
                    return 0.03073
                } else {
                    return -0.09071
                }
            }
        } else {
            if f[5] <= -0.03910 {
                if f[0] <= 0.86300 {
                    return -0.08690
                } else {
                    return 0.00016
                }
            } else {
                if f[5] <= -0.01580 {
                    return 0.02928
                } else {
                    return 0.00004
                }
            }
        }
    }

    private static func pacTree187(_ f: [Double]) -> Double {
        if f[4] <= 0.39500 {
            if f[8] <= -0.11100 {
                if f[3] <= -0.48100 {
                    return -0.00084
                } else {
                    return -0.08877
                }
            } else {
                if f[2] <= 0.90000 {
                    return 0.08267
                } else {
                    return -0.03565
                }
            }
        } else {
            if f[1] <= 0.89600 {
                if f[9] <= 1.11000 {
                    return -0.02036
                } else {
                    return 0.05903
                }
            } else {
                if f[8] <= -0.11100 {
                    return 0.01153
                } else {
                    return -0.00609
                }
            }
        }
    }

    private static func pacTree188(_ f: [Double]) -> Double {
        if f[7] <= 0.99900 {
            if f[8] <= -9.00000 {
                if f[4] <= 1.01900 {
                    return -0.00300
                } else {
                    return 0.05437
                }
            } else {
                if f[9] <= -1.25400 {
                    return -0.04933
                } else {
                    return 0.00280
                }
            }
        } else {
            if f[0] <= 0.44100 {
                return -0.09897
            } else {
                if f[0] <= 0.74700 {
                    return 0.03937
                } else {
                    return -0.02622
                }
            }
        }
    }

    private static func pacTree189(_ f: [Double]) -> Double {
        if f[10] <= 4.99000 {
            if f[8] <= -9.00000 {
                if f[5] <= 0.00580 {
                    return -0.02755
                } else {
                    return 0.01909
                }
            } else {
                if f[0] <= 0.44100 {
                    return 0.30139
                } else {
                    return -0.04340
                }
            }
        } else {
            if f[7] <= 0.66900 {
                if f[5] <= 0.02870 {
                    return -0.04028
                } else {
                    return 0.03258
                }
            } else {
                if f[0] <= 0.71700 {
                    return 0.06495
                } else {
                    return 0.00162
                }
            }
        }
    }

    private static func pacTree190(_ f: [Double]) -> Double {
        if f[6] <= 0.04230 {
            if f[2] <= 3.00000 {
                if f[7] <= 0.99900 {
                    return 0.00612
                } else {
                    return -0.01302
                }
            } else {
                if f[3] <= 0.99100 {
                    return -0.07813
                } else {
                    return 0.06098
                }
            }
        } else {
            if f[1] <= 1.14700 {
                if f[3] <= 0.96600 {
                    return -0.00886
                } else {
                    return -0.06434
                }
            } else {
                if f[5] <= 0.01590 {
                    return -0.02623
                } else {
                    return 0.05526
                }
            }
        }
    }

    private static func pacTree191(_ f: [Double]) -> Double {
        if f[2] <= 0.66700 {
            if f[3] <= 0.93300 {
                if f[4] <= 0.62500 {
                    return 0.08011
                } else {
                    return -0.01844
                }
            } else {
                if f[0] <= 0.86300 {
                    return -0.16494
                } else {
                    return 0.01521
                }
            }
        } else {
            if f[1] <= 1.11300 {
                if f[5] <= 0.01410 {
                    return -0.02033
                } else {
                    return 0.00616
                }
            } else {
                if f[3] <= -0.34600 {
                    return -0.06682
                } else {
                    return 0.01321
                }
            }
        }
    }

    private static func pacTree192(_ f: [Double]) -> Double {
        if f[1] <= 1.44300 {
            if f[1] <= 1.11300 {
                if f[3] <= -0.48100 {
                    return 0.07758
                } else {
                    return -0.00531
                }
            } else {
                if f[3] <= -0.34600 {
                    return -0.07063
                } else {
                    return 0.01514
                }
            }
        } else {
            if f[6] <= 0.01410 {
                if f[6] <= -0.00640 {
                    return -0.02928
                } else {
                    return 0.05440
                }
            } else {
                if f[3] <= 0.99400 {
                    return -0.07074
                } else {
                    return 0.05049
                }
            }
        }
    }

    private static func pacTree193(_ f: [Double]) -> Double {
        if f[4] <= 1.95100 {
            if f[8] <= 0.96400 {
                if f[7] <= 0.82300 {
                    return -0.00357
                } else {
                    return 0.00894
                }
            } else {
                if f[4] <= 0.94900 {
                    return 0.03550
                } else {
                    return -0.05744
                }
            }
        } else {
            if f[0] <= 1.15900 {
                if f[8] <= -0.63000 {
                    return -0.03075
                } else {
                    return -0.08570
                }
            } else {
                return 0.04030
            }
        }
    }

    private static func pacTree194(_ f: [Double]) -> Double {
        if f[0] <= 1.41200 {
            if f[0] <= 1.03600 {
                if f[5] <= 0.05120 {
                    return 0.00230
                } else {
                    return -0.03259
                }
            } else {
                if f[9] <= 0.92200 {
                    return -0.05496
                } else {
                    return 0.10654
                }
            }
        } else {
            if f[5] <= 0.05120 {
                if f[6] <= 0.00180 {
                    return 0.09571
                } else {
                    return -0.02721
                }
            } else {
                return 0.19476
            }
        }
    }

    private static func pacTree195(_ f: [Double]) -> Double {
        if f[1] <= 1.44300 {
            if f[0] <= 0.96400 {
                if f[7] <= 0.82300 {
                    return -0.00253
                } else {
                    return 0.01500
                }
            } else {
                if f[3] <= -0.58500 {
                    return 0.12883
                } else {
                    return -0.02158
                }
            }
        } else {
            if f[6] <= 0.01410 {
                if f[0] <= 0.66000 {
                    return -0.04858
                } else {
                    return 0.03757
                }
            } else {
                if f[10] <= 3.51000 {
                    return -0.02048
                } else {
                    return -0.08808
                }
            }
        }
    }

    private static func pacTree196(_ f: [Double]) -> Double {
        if f[8] <= 0.84600 {
            if f[9] <= 0.87200 {
                if f[2] <= 1.00000 {
                    return 0.00888
                } else {
                    return -0.00844
                }
            } else {
                if f[2] <= 1.10000 {
                    return -0.00117
                } else {
                    return 0.06508
                }
            }
        } else {
            if f[9] <= 0.80600 {
                if f[10] <= 17.92000 {
                    return -0.02283
                } else {
                    return 0.07679
                }
            } else {
                if f[10] <= 9.65000 {
                    return 0.02583
                } else {
                    return -0.05486
                }
            }
        }
    }

    private static func pacTree197(_ f: [Double]) -> Double {
        if f[2] <= 0.66700 {
            if f[3] <= 0.93300 {
                if f[4] <= 1.16700 {
                    return 0.02551
                } else {
                    return -0.07723
                }
            } else {
                if f[10] <= 8.78000 {
                    return -0.03860
                } else {
                    return -0.18564
                }
            }
        } else {
            if f[10] <= 4.99000 {
                if f[8] <= -9.00000 {
                    return 0.00424
                } else {
                    return -0.03534
                }
            } else {
                if f[1] <= 1.01600 {
                    return -0.00926
                } else {
                    return 0.01602
                }
            }
        }
    }

    private static func pacTree198(_ f: [Double]) -> Double {
        if f[4] <= 0.39500 {
            if f[8] <= -0.11100 {
                if f[5] <= -0.00140 {
                    return -0.00932
                } else {
                    return -0.08704
                }
            } else {
                if f[1] <= 1.03900 {
                    return 0.06023
                } else {
                    return -0.04808
                }
            }
        } else {
            if f[1] <= 1.22100 {
                if f[6] <= 0.05870 {
                    return 0.00567
                } else {
                    return -0.03443
                }
            } else {
                if f[7] <= 0.78200 {
                    return -0.03030
                } else {
                    return 0.02276
                }
            }
        }
    }

    private static func pacTree199(_ f: [Double]) -> Double {
        if f[6] <= -0.05700 {
            if f[4] <= 0.96500 {
                if f[0] <= 0.71700 {
                    return 0.07122
                } else {
                    return -0.02983
                }
            } else {
                if f[5] <= -0.06340 {
                    return 0.02760
                } else {
                    return -0.08955
                }
            }
        } else {
            if f[5] <= -0.03910 {
                if f[0] <= 0.86300 {
                    return -0.08375
                } else {
                    return 0.00450
                }
            } else {
                if f[5] <= -0.01580 {
                    return 0.03063
                } else {
                    return -0.00025
                }
            }
        }
    }

    static func score(_ f: [Double]) -> Double {
        var s = 0.0
        s += pacTree0(f)
        s += pacTree1(f)
        s += pacTree2(f)
        s += pacTree3(f)
        s += pacTree4(f)
        s += pacTree5(f)
        s += pacTree6(f)
        s += pacTree7(f)
        s += pacTree8(f)
        s += pacTree9(f)
        s += pacTree10(f)
        s += pacTree11(f)
        s += pacTree12(f)
        s += pacTree13(f)
        s += pacTree14(f)
        s += pacTree15(f)
        s += pacTree16(f)
        s += pacTree17(f)
        s += pacTree18(f)
        s += pacTree19(f)
        s += pacTree20(f)
        s += pacTree21(f)
        s += pacTree22(f)
        s += pacTree23(f)
        s += pacTree24(f)
        s += pacTree25(f)
        s += pacTree26(f)
        s += pacTree27(f)
        s += pacTree28(f)
        s += pacTree29(f)
        s += pacTree30(f)
        s += pacTree31(f)
        s += pacTree32(f)
        s += pacTree33(f)
        s += pacTree34(f)
        s += pacTree35(f)
        s += pacTree36(f)
        s += pacTree37(f)
        s += pacTree38(f)
        s += pacTree39(f)
        s += pacTree40(f)
        s += pacTree41(f)
        s += pacTree42(f)
        s += pacTree43(f)
        s += pacTree44(f)
        s += pacTree45(f)
        s += pacTree46(f)
        s += pacTree47(f)
        s += pacTree48(f)
        s += pacTree49(f)
        s += pacTree50(f)
        s += pacTree51(f)
        s += pacTree52(f)
        s += pacTree53(f)
        s += pacTree54(f)
        s += pacTree55(f)
        s += pacTree56(f)
        s += pacTree57(f)
        s += pacTree58(f)
        s += pacTree59(f)
        s += pacTree60(f)
        s += pacTree61(f)
        s += pacTree62(f)
        s += pacTree63(f)
        s += pacTree64(f)
        s += pacTree65(f)
        s += pacTree66(f)
        s += pacTree67(f)
        s += pacTree68(f)
        s += pacTree69(f)
        s += pacTree70(f)
        s += pacTree71(f)
        s += pacTree72(f)
        s += pacTree73(f)
        s += pacTree74(f)
        s += pacTree75(f)
        s += pacTree76(f)
        s += pacTree77(f)
        s += pacTree78(f)
        s += pacTree79(f)
        s += pacTree80(f)
        s += pacTree81(f)
        s += pacTree82(f)
        s += pacTree83(f)
        s += pacTree84(f)
        s += pacTree85(f)
        s += pacTree86(f)
        s += pacTree87(f)
        s += pacTree88(f)
        s += pacTree89(f)
        s += pacTree90(f)
        s += pacTree91(f)
        s += pacTree92(f)
        s += pacTree93(f)
        s += pacTree94(f)
        s += pacTree95(f)
        s += pacTree96(f)
        s += pacTree97(f)
        s += pacTree98(f)
        s += pacTree99(f)
        s += pacTree100(f)
        s += pacTree101(f)
        s += pacTree102(f)
        s += pacTree103(f)
        s += pacTree104(f)
        s += pacTree105(f)
        s += pacTree106(f)
        s += pacTree107(f)
        s += pacTree108(f)
        s += pacTree109(f)
        s += pacTree110(f)
        s += pacTree111(f)
        s += pacTree112(f)
        s += pacTree113(f)
        s += pacTree114(f)
        s += pacTree115(f)
        s += pacTree116(f)
        s += pacTree117(f)
        s += pacTree118(f)
        s += pacTree119(f)
        s += pacTree120(f)
        s += pacTree121(f)
        s += pacTree122(f)
        s += pacTree123(f)
        s += pacTree124(f)
        s += pacTree125(f)
        s += pacTree126(f)
        s += pacTree127(f)
        s += pacTree128(f)
        s += pacTree129(f)
        s += pacTree130(f)
        s += pacTree131(f)
        s += pacTree132(f)
        s += pacTree133(f)
        s += pacTree134(f)
        s += pacTree135(f)
        s += pacTree136(f)
        s += pacTree137(f)
        s += pacTree138(f)
        s += pacTree139(f)
        s += pacTree140(f)
        s += pacTree141(f)
        s += pacTree142(f)
        s += pacTree143(f)
        s += pacTree144(f)
        s += pacTree145(f)
        s += pacTree146(f)
        s += pacTree147(f)
        s += pacTree148(f)
        s += pacTree149(f)
        s += pacTree150(f)
        s += pacTree151(f)
        s += pacTree152(f)
        s += pacTree153(f)
        s += pacTree154(f)
        s += pacTree155(f)
        s += pacTree156(f)
        s += pacTree157(f)
        s += pacTree158(f)
        s += pacTree159(f)
        s += pacTree160(f)
        s += pacTree161(f)
        s += pacTree162(f)
        s += pacTree163(f)
        s += pacTree164(f)
        s += pacTree165(f)
        s += pacTree166(f)
        s += pacTree167(f)
        s += pacTree168(f)
        s += pacTree169(f)
        s += pacTree170(f)
        s += pacTree171(f)
        s += pacTree172(f)
        s += pacTree173(f)
        s += pacTree174(f)
        s += pacTree175(f)
        s += pacTree176(f)
        s += pacTree177(f)
        s += pacTree178(f)
        s += pacTree179(f)
        s += pacTree180(f)
        s += pacTree181(f)
        s += pacTree182(f)
        s += pacTree183(f)
        s += pacTree184(f)
        s += pacTree185(f)
        s += pacTree186(f)
        s += pacTree187(f)
        s += pacTree188(f)
        s += pacTree189(f)
        s += pacTree190(f)
        s += pacTree191(f)
        s += pacTree192(f)
        s += pacTree193(f)
        s += pacTree194(f)
        s += pacTree195(f)
        s += pacTree196(f)
        s += pacTree197(f)
        s += pacTree198(f)
        s += pacTree199(f)
        return s
    }

    /// 分数超过该阈值判为房早。
    static let threshold = 0.10
}
